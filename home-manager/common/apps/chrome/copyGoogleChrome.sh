app_dst="/Applications/Google Chrome.app"
if [ ! -d "$app_dst" ]; then
  cp -R "@google-chrome@/Applications/Google Chrome.app" "$app_dst"
  chmod -R u+w "$app_dst"
fi
