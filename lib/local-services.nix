# One place for the values a caller and a listener must agree on, so a change here moves both sides
{
  # strata-serve's loopback port, used by its unit, pi's models.json, pi's autostart check, ComfyUI's unload call and Open WebUI
  strataPort = 8792;

  # ComfyUI's port, used by strata-comfyui-yield's queue check and by the firewall that opens it to the LAN
  comfyuiPort = 8188;

  # The --context strata install loads, which pi's models.json has to advertise to fit a request in one turn
  strataContext = 65536;
}
