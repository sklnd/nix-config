{
  config,
  pkgs,
  ...
}: let
  garageDoors = [
    # Add Door 1 here once it has a Shelly installed.
    {
      number = 2;
      reed = "binary_sensor.garage_garage_door_2_input_100";
      relay = "switch.garage_garage_door_2";
    }
  ];

  garageDoor = {
    number,
    reed,
    relay,
  }: let
    id = "garage_door_${toString number}";
    pulse = reedState: [
      {
        condition = "state";
        entity_id = reed;
        state = reedState;
      }
      {
        condition = "state";
        entity_id = relay;
        state = "off";
      }
      {
        action = "switch.turn_on";
        target.entity_id = relay;
      }
    ];
  in {
    name = "Garage Door ${toString number}";
    unique_id = id;
    device_class = "garage";
    availability = "{{ has_value('${reed}') and has_value('${relay}') }}";
    # shortcut: the closed sensor can't detect movement; add position feedback for that.
    state = "{{ 'closed' if is_state('${reed}', 'off') else 'open' }}";
    open_cover = pulse "off";
    close_cover = pulse "on";
  };
in {
  imports = [./tailscale-services.nix];

  services.tailscale.serviceUpstreams.homeassistant = "http://127.0.0.1:${toString (config.services.home-assistant.config.http.server_port or 8123)}";

  environment.systemPackages = with pkgs; [
    home-manager
  ];

  # Needed for python-xbox.
  # This is marked insecure for timing attack reasons, which isn't relevant for HA on a private network.
  # https://github.com/tlsfuzzer/python-ecdsa/issues/330
  nixpkgs.config.permittedInsecurePackages = [
    "python3.13-ecdsa-0.19.1"
  ];

  services.home-assistant = {
    enable = true;
    extraComponents = [
      "analytics"
      "aranet"
      "esphome"
      "hue"
      "isal"
      "met"
      "nut"
      "radio_browser"
      "shelly"
      "shopping_list"
      "sonos"
      "unifi"
      "weatherflow"
      "weatherflow_cloud"
    ];
    extraPackages = python3Packages:
      with python3Packages; [
        androidtvremote2
        gtts
        pyatv
        pychromecast
        python-otbr-api
        python-xbox
        soco
        uiprotect
        unifi-discovery
        xboxapi
        ical
      ];
    config = {
      # Includes dependencies for a basic setup
      # https://www.home-assistant.io/integrations/default_config/
      default_config = {};

      automation = [
        {
          id = "office_apc_on_battery";
          alias = "Office UPS switched to battery";
          triggers = [
            {
              trigger = "template";
              value_template = "{{ 'OB' in states('sensor.office_apc_status_data').split() }}";
            }
          ];
          actions = [
            {
              action = "notify.mobile_app_pixel_10_pro_xl";
              data = {
                title = "Power outage";
                message = "The office UPS switched to battery power.";
              };
            }
          ];
        }
        {
          id = "garage_door_notification";
          alias = "Notify when a garage door opens or closes";
          mode = "queued";
          triggers =
            builtins.concatMap ({
              number,
              reed,
              ...
            }: [
              {
                trigger = "state";
                entity_id = reed;
                from = "off";
                to = "on";
                id = "Garage Door ${toString number} opened";
              }
              {
                trigger = "state";
                entity_id = reed;
                from = "on";
                to = "off";
                id = "Garage Door ${toString number} closed";
              }
            ])
            garageDoors;
          actions = [
            {
              action = "notify.mobile_app_pixel_10_pro_xl";
              data = {
                title = "Garage Door";
                message = "{{ trigger.id }}.";
              };
            }
          ];
        }
      ];

      template = [
        {
          cover = map garageDoor garageDoors;
        }
      ];
    };
  };
}
