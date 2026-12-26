install -Dm444 -t "$out/share/applications" @contents@/usr/share/applications/*.desktop
cp -r @contents@/usr/share/icons "$out/share/icons"
