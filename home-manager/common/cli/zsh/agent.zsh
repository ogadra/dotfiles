# Routes `agent` calls to whichever agent CLI spawned the caller (CLAUDECODE marks Claude Code, CODEX_THREAD_ID marks Codex, PI_SESSION_ID marks pi, CHISEL_SESSION_DB marks Devin, GROK_AGENT=1 marks Grok, earlier ones win when nested).
agent() {
    if [[ -n $CLAUDECODE || (-z $CODEX_THREAD_ID && -z $PI_SESSION_ID && -z $CHISEL_SESSION_DB && $GROK_AGENT != 1) ]]; then
        command claude "$@"
        return
    fi
    if [[ -n $CODEX_THREAD_ID ]]; then
        # `codex exec` is the print mode and reads the schema from a file, so -p/--print become the subcommand and --json-schema a temp file
        local -a args
        local schema_file print_mode=0
        while (($#)); do
            case $1 in
                -p | --print)
                    shift
                    ;;
                --json-schema)
                    schema_file=$(mktemp)
                    print -r -- "$2" >"$schema_file"
                    args+=(--output-schema "$schema_file")
                    shift
                    (($#)) && shift
                    ;;
                *)
                    args+=("$1")
                    shift
                    ;;
            esac
        done
        if ((print_mode)); then
            # --ephemeral keeps print sessions out of `codex resume`, the counterpart of the Devin hidden flag below
            command codex exec --ephemeral --skip-git-repo-check "${args[@]}"
        else
            command codex "${args[@]}"
        fi
        local ret=$?
        [[ -n $schema_file ]] && command rm -f -- "$schema_file"
        return $ret
    fi
    if [[ -n $PI_SESSION_ID ]]; then
        # `pi -p` has no --json-schema flag, so the schema is folded into the -p prompt; the child inherits PI_PROVIDER/PI_MODEL, so it runs the caller's model.
        local -a args
        local schema
        while (($#)); do
            case $1 in
                --json-schema)
                    schema=$2
                    shift
                    (($#)) && shift
                    ;;
                -p | --print)
                    args+=(-p --no-session)
                    shift
                    # -p's prompt argument is optional, so a flag or no argument means the prompt is stdin.
                    if [[ -z ${1-} || $1 == -* ]]; then
                        args+=("$(cat)")
                    fi
                    ;;
                *)
                    args+=("$1")
                    shift
                    ;;
            esac
        done
        if [[ -n $schema ]]; then
            local i
            for ((i = 1; i < $#args; i++)); do
                # The prompt is the first non-flag argument after -p; without one the schema is dropped
                if [[ ${args[i]} == -p && ${args[i + 1]} != -* ]]; then
                    args[i+1]+=$'\n\n'"Reply with only a JSON object conforming to this JSON Schema, without markdown fences:"$'\n'"$schema"
                    break
                fi
            done
        fi
        command pi "${args[@]}"
        return $?
    fi
    # Reached only when GROK_AGENT=1 and the Claude, Codex, pi, and Devin markers are unset.
    if [[ -z $CHISEL_SESSION_DB ]]; then
        # grok -p takes the prompt as the option value; --json-schema prints a wrapper and stdout is the structuredOutput object.
        local -a args
        local schema grok_ret jq_ret prompt_file=
        while (($#)); do
            case $1 in
                --json-schema)
                    schema=$2
                    args+=("$1" "$2")
                    shift
                    (($#)) && shift
                    ;;
                -p | --print | --single)
                    # -p consumes the next argument, so a flag or no argument means the prompt is stdin and --prompt-file is the single-turn form that can carry it.
                    if [[ -z ${2-} || ${2-} == -* ]]; then
                        prompt_file=$(mktemp)
                        cat >"$prompt_file"
                        args+=(--prompt-file "$prompt_file")
                        shift
                    else
                        args+=("$1")
                        shift
                    fi
                    ;;
                *)
                    args+=("$1")
                    shift
                    ;;
            esac
        done
        # GROK_AGENT=1 marks this shell, and the CLI also reads that variable as an agent name.
        if [[ -n $schema ]]; then
            env -u GROK_AGENT grok "${args[@]}" | command jq -e '.structuredOutput'
            grok_ret=${pipestatus[1]} jq_ret=${pipestatus[2]}
            [[ -n $prompt_file ]] && command rm -f -- "$prompt_file"
            [[ $grok_ret -eq 0 ]] || return $grok_ret
            return $jq_ret
        fi
        env -u GROK_AGENT grok "${args[@]}"
        grok_ret=$?
        [[ -n $prompt_file ]] && command rm -f -- "$prompt_file"
        return $grok_ret
    fi
    # `devin -p` has no --json-schema flag, so the schema is folded into the -p prompt
    local -a args
    local schema prompt_file=
    while (($#)); do
        case $1 in
            --json-schema)
                schema=$2
                shift
                (($#)) && shift
                ;;
            -p | --print)
                # -p's prompt argument is optional, so a flag or no argument means the prompt is stdin and --prompt-file carries it.
                if [[ -z ${2-} || ${2-} == -* ]]; then
                    prompt_file=$(mktemp)
                    cat >"$prompt_file"
                    args+=(-p --prompt-file "$prompt_file")
                    shift
                else
                    args+=("$1")
                    shift
                fi
                ;;
            *)
                args+=("$1")
                shift
                ;;
        esac
    done
    if [[ -n $prompt_file && -n $schema ]]; then
        printf '\n\nReply with only a JSON object conforming to this JSON Schema, without markdown fences:\n%s\n' "$schema" >>"$prompt_file"
    elif [[ -n $schema ]]; then
        local i
        for ((i = 1; i < $#args; i++)); do
            # The prompt is the first non-flag argument after -p/--print; without one the schema is dropped
            if [[ (${args[i]} == -p || ${args[i]} == --print) && ${args[i + 1]} != -* ]]; then
                args[i+1]+=$'\n\n'"Reply with only a JSON object conforming to this JSON Schema, without markdown fences:"$'\n'"$schema"
                break
            fi
        done
    fi
    command devin "${args[@]}"
    local ret=$?
    [[ -n $prompt_file ]] && command rm -f -- "$prompt_file"
    # `devin -p` has no flag to skip session recording, so mark the sessions hidden afterwards to keep them out of `devin -r`.
    if ((${args[(Ie)-p]} || ${args[(Ie)--print]})); then
        (
            # Interactive user messages carry chisel/client-message-id but print and summarizer sessions never do, and the summarizer spawned later is itself a print session that sweeps itself on exit.
            nix run nixpkgs#sqlite -- "$CHISEL_SESSION_DB" "
                UPDATE sessions SET hidden = 1 WHERE hidden = 0
                  AND EXISTS (SELECT 1 FROM message_nodes m WHERE m.session_id = sessions.id
                    AND json_extract(m.chat_message, '$.role') = 'user')
                  AND NOT EXISTS (SELECT 1 FROM message_nodes m WHERE m.session_id = sessions.id
                    AND json_extract(m.chat_message, '$.metadata.extensions.\"chisel/client-message-id\"') IS NOT NULL)
            " >/dev/null 2>&1
        ) &!
    fi
    return $ret
}
