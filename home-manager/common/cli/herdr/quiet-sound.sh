ffmpeg -loglevel error -i @0@ -filter:a volume=0.267 $out.mp3
mv $out.mp3 $out
