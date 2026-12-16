ffmpeg -loglevel error -i @src@ -filter:a volume=0.267 $out.mp3
mv $out.mp3 $out
