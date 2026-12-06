{timezone}: let
  source = {
    type = "prometheus";
    uid = "\${weatherSource}";
  };
  target = refId: legendFormat: expr: {inherit refId legendFormat expr;};
  panel = id: title: type: unit: gridPos: targets: {
    inherit id title type gridPos targets;
    datasource = source;
    fieldConfig.defaults.unit = unit;
  };
  trend = id: title: unit: x: y: targets:
    panel id title "timeseries" unit {
      inherit x y;
      w = 12;
      h = 8;
    }
    targets;
  graph = id: title: unit: x: y: expr:
    trend id title unit x y [(target "A" title expr)];
  instant = legend: expr:
    (target "A" legend expr)
    // {
      instant = true;
      range = false;
    };
  stat = id: title: unit: x: expr:
    (panel id title "stat" unit {
      inherit x;
      y = 0;
      w = 4;
      h = 4;
    } [(instant title expr)])
    // {
      description = "Evaluated at the end of this panel's time range.";
      options.graphMode = "none";
    };
  bySector = id: title: unit: x: expr:
    (panel id title "bargauge" unit {
      inherit x;
      y = 28;
      w = 12;
      h = 8;
    } [(instant "{{sector}}" expr)])
    // {options.orientation = "horizontal";};
  storm = name: kind: iconColor: let
    reading = ''tempest_event_timestamp_seconds{event="${kind}"}'';
  in {
    inherit name iconColor;
    datasource = source;
    enable = true;
    useValueForTime = true;
    titleFormat = name;
    target = {
      refId = "Anno";
      interval = "30s";
      expr = "((${reading} > 0) and (time() - ${reading} < 300)) * 1000";
    };
  };
  celsius = "tempest_temperature_celsius";
  fahrenheit = "${celsius} * 9 / 5 + 32";
  gustMph = "tempest_wind_gust_meters_per_second / 0.44704";
  rainToday = "tempest_rain_today_millimeters / 25.4";
  rainCoverage = "Totals include only reports the collector received. Missing readings are not zero rain.";
  gamma = "ln(tempest_humidity_percent / 100) + 17.62 * ${celsius} / (243.12 + ${celsius})";
  dewPointF = "((243.12 * (${gamma}) / (17.62 - (${gamma}))) * 9 / 5 + 32) and (tempest_humidity_percent > 0)";
  windSamples = "sum by (sector) (increase(tempest_wind_observations_total[$__range]))";
in {
  inherit timezone;
  uid = "tempest-weather";
  title = "Tempest Weather";
  schemaVersion = 39;
  tags = ["weather"];
  refresh = "1m";
  time = {
    from = "now-24h";
    to = "now";
  };
  templating.list = [
    {
      name = "weatherSource";
      type = "datasource";
      query = "prometheus";
      regex = "/^Prometheus$/";
      hide = 2;
    }
  ];
  annotations.list = [
    (storm "Rain started" "rain_start" "#5794F2")
    (storm "Lightning detected" "lightning" "#FADE2A")
  ];
  panels = [
    (stat 7 "Temperature" "fahrenheit" 0 fahrenheit)
    (stat 8 "Dew point" "fahrenheit" 4 dewPointF)
    (stat 9 "Gust" "velocitymph" 8 gustMph)
    ((stat 10 "Rain since midnight" "suffix: in" 12 rainToday)
      // {description = "Total since local midnight at the end of this panel's time range. ${rainCoverage}";})
    ((stat 11 "High" "fahrenheit" 16 "max_over_time(${celsius}[$__range]) * 9 / 5 + 32")
      // {timeFrom = "now/d";})
    ((stat 12 "Low" "fahrenheit" 20 "min_over_time(${celsius}[$__range]) * 9 / 5 + 32")
      // {timeFrom = "now/d";})
    (trend 1 "Temperature and dew point" "fahrenheit" 0 4 [
      (target "A" "Temperature" fahrenheit)
      (target "B" "Dew point" dewPointF)
    ])
    (graph 4 "Station pressure" "suffix: mbar" 12 4 "tempest_pressure_hectopascals")
    (graph 13 "Rain rate" "suffix: in/h" 0 12 "tempest_rain_millimeters * 60 / 25.4")
    ((trend 14 "Rain totals" "suffix: in" 12 12 [
        (target "A" "Since midnight" rainToday)
        (target "B" "Rolling 7 days" "tempest_rain_7d_millimeters / 25.4")
      ])
      // {description = rainCoverage;})
    (trend 3 "Wind" "velocitymph" 0 20 [
      (target "A" "Average" "tempest_wind_speed_meters_per_second / 0.44704")
      (target "B" "Gust" gustMph)
    ])
    (graph 2 "Humidity" "percent" 12 20 "tempest_humidity_percent")
    # shortcut: use native compass-sector bars; add a polar panel if the rose shape is needed.
    ((bySector 15 "Wind frequency by direction (excluding calm)" "percent" 0
        "sort_desc(100 * (${windSamples} > 0) / scalar(sum(${windSamples})))")
      // {
        fieldConfig.defaults = {
          unit = "percent";
          min = 0;
          max = 100;
        };
      })
    (bySector 16 "Strongest sampled gust by direction" "velocitymph" 12
      "sort_desc(max by (sector) (max_over_time(tempest_sector_gust_meters_per_second[$__range])) / 0.44704)")
    (graph 5 "Battery" "volt" 0 36 "tempest_battery_volts")
    (graph 6 "Observation age" "s" 12 36 "time() - tempest_observation_timestamp_seconds")
  ];
}
