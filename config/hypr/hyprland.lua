local bind, dsp = hl.bind, hl.dsp
local terminal = 'kitty'
local active_border = { colors = { 'rgba(33ccffee)', 'rgba(00ff99ee)' }, angle = 45 }
local nav_border = { colors = { 'rgba(ff9500ee)', 'rgba(ffcc00ee)' }, angle = 45 }

-- Left Dell, center Dell, then laptop.
hl.monitor({ output = 'DVI-I-1', mode = '2560x1440@60', position = '0x0', scale = 1 })
hl.monitor({ output = 'DVI-I-2', mode = '2560x1440@60', position = '2560x0', scale = 1 })
hl.monitor({ output = 'eDP-1', mode = '3024x1890@60', position = '5120x0', scale = 2 })
hl.monitor({ output = '', mode = 'preferred', position = 'auto', scale = 'auto' })

hl.env('XCURSOR_SIZE', '24')
hl.env('HYPRCURSOR_SIZE', '24')
hl.env('SSH_AUTH_SOCK', os.getenv('HOME') .. '/.bitwarden-ssh-agent.sock')

hl.on('hyprland.start', function()
    hl.exec_cmd('nm-applet')
    hl.exec_cmd('noctalia')
    hl.exec_cmd('hypridle')
    hl.exec_cmd('tailscale systray')
    hl.exec_cmd('hyprctl setcursor Bibata-Modern-Ice 24')
    hl.exec_cmd('gnome-keyring-daemon --start --components=secrets,pkcs11')
    hl.exec_cmd('dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP SSH_AUTH_SOCK')
end)

hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 20,
        border_size = 2,
        col = { active_border = active_border, inactive_border = 'rgba(595959aa)' },
        resize_on_border = true,
        allow_tearing = false,
        layout = 'dwindle',
    },
    decoration = {
        rounding = 10,
        rounding_power = 2,
        active_opacity = 1.0,
        inactive_opacity = 1.0,
        shadow = { enabled = true, range = 4, render_power = 3, color = 'rgba(1a1a1aee)' },
        blur = { enabled = true, size = 3, passes = 1, vibrancy = 0.1696 },
    },
    animations = { enabled = true },
    dwindle = { preserve_split = true },
    master = { new_status = 'master' },
    misc = { force_default_wallpaper = 0, disable_hyprland_logo = false },
    input = {
        kb_layout = 'us',
        kb_variant = '',
        kb_model = '',
        kb_options = 'caps:escape',
        follow_mouse = 1,
        sensitivity = 0,
        touchpad = {
            natural_scroll = false,
            disable_while_typing = true,
            clickfinger_behavior = true,
            tap_to_click = false,
        },
    },
})

hl.gesture({ fingers = 3, direction = 'horizontal', action = 'workspace' })
hl.device({ name = 'epic-mouse-v1', sensitivity = -0.5 })

hl.curve('easeOutQuint', { type = 'bezier', points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve('easeInOutCubic', { type = 'bezier', points = { { 0.65, 0.05 }, { 0.36, 1 } } })
hl.curve('linear', { type = 'bezier', points = { { 0, 0 }, { 1, 1 } } })
hl.curve('almostLinear', { type = 'bezier', points = { { 0.5, 0.5 }, { 0.75, 1 } } })
hl.curve('quick', { type = 'bezier', points = { { 0.15, 0 }, { 0.1, 1 } } })
hl.animation({ leaf = 'global', enabled = true, speed = 10, bezier = 'default' })
hl.animation({ leaf = 'border', enabled = true, speed = 5.39, bezier = 'easeOutQuint' })
hl.animation({ leaf = 'windows', enabled = true, speed = 4.79, bezier = 'easeOutQuint' })
hl.animation({ leaf = 'windowsIn', enabled = true, speed = 4.1, bezier = 'easeOutQuint', style = 'popin 87%' })
hl.animation({ leaf = 'windowsOut', enabled = true, speed = 1.49, bezier = 'linear', style = 'popin 87%' })
hl.animation({ leaf = 'fadeIn', enabled = true, speed = 1.73, bezier = 'almostLinear' })
hl.animation({ leaf = 'fadeOut', enabled = true, speed = 1.46, bezier = 'almostLinear' })
hl.animation({ leaf = 'fade', enabled = true, speed = 3.03, bezier = 'quick' })
hl.animation({ leaf = 'layers', enabled = true, speed = 3.81, bezier = 'easeOutQuint' })
hl.animation({ leaf = 'layersIn', enabled = true, speed = 4, bezier = 'easeOutQuint', style = 'fade' })
hl.animation({ leaf = 'layersOut', enabled = true, speed = 1.5, bezier = 'linear', style = 'fade' })
hl.animation({ leaf = 'fadeLayersIn', enabled = true, speed = 1.79, bezier = 'almostLinear' })
hl.animation({ leaf = 'fadeLayersOut', enabled = true, speed = 1.39, bezier = 'almostLinear' })
hl.animation({ leaf = 'workspaces', enabled = true, speed = 1.94, bezier = 'almostLinear', style = 'fade' })
hl.animation({ leaf = 'workspacesIn', enabled = true, speed = 1.21, bezier = 'almostLinear', style = 'fade' })
hl.animation({ leaf = 'workspacesOut', enabled = true, speed = 1.94, bezier = 'almostLinear', style = 'fade' })
hl.animation({ leaf = 'zoomFactor', enabled = true, speed = 7, bezier = 'quick' })

hl.workspace_rule({ workspace = '1', monitor = 'DVI-I-2' })
hl.workspace_rule({ workspace = '2', monitor = 'DVI-I-2' })
hl.workspace_rule({ workspace = 'name:terminal', monitor = 'DVI-I-2' })
hl.workspace_rule({ workspace = '3', monitor = 'DVI-I-1' })
hl.workspace_rule({ workspace = '4', monitor = 'DVI-I-1' })
hl.workspace_rule({ workspace = '5', monitor = 'DVI-I-1' })
hl.workspace_rule({ workspace = 'name:browser', monitor = 'DVI-I-1' })
hl.workspace_rule({ workspace = 'name:vscode', monitor = 'DVI-I-1' })
hl.workspace_rule({ workspace = 'name:music', monitor = 'eDP-1' })
hl.workspace_rule({ workspace = 'name:chats', monitor = 'eDP-1' })

local workspace_apps = { terminal = terminal, browser = 'firefox' }
hl.on('workspace.created', function(workspace)
    local app = workspace_apps[workspace.name]
    if app and workspace.is_empty then
        hl.exec_cmd(app)
    end
end)

hl.window_rule({ match = { class = '.*' }, suppress_event = 'maximize' })
hl.window_rule({ match = { class = '^(wezterm|kitty)$' }, workspace = 'name:terminal' })
hl.window_rule({ match = { class = 'firefox' }, workspace = 'name:browser' })
hl.window_rule({ match = { class = 'code' }, workspace = 'name:vscode' })
hl.window_rule({ match = { title = '^YouTube Music$' }, workspace = 'name:music' })
hl.window_rule({ match = { class = '^(Slack|Signal|slack|signal)$' }, workspace = 'name:chats' })

local directions = { H = 'left', J = 'down', K = 'up', L = 'right' }
local named_workspaces = { B = 'browser', T = 'terminal', V = 'vscode', M = 'music', C = 'chats' }

-- Global and navigation mode share the same movement and workspace keys.
local function bind_navigation(prefix)
    for key, direction in pairs(directions) do
        bind(prefix .. key, dsp.focus({ direction = direction }))
        bind(prefix .. 'SHIFT + ' .. key, dsp.window.move({ direction = direction }))
    end
    for workspace = 1, 10 do
        local key = workspace % 10
        bind(prefix .. key, dsp.focus({ workspace = workspace }))
        bind(prefix .. 'SHIFT + ' .. key, dsp.window.move({ workspace = workspace }))
    end
    for key, name in pairs(named_workspaces) do
        local workspace = 'name:' .. name
        bind(prefix .. key, dsp.focus({ workspace = workspace }))
        bind(prefix .. 'SHIFT + ' .. key, dsp.window.move({ workspace = workspace }))
    end
    bind(prefix .. 'X', dsp.window.close())
    bind(prefix .. 'F', dsp.window.float({ action = 'toggle' }))
    bind(prefix .. 'P', dsp.window.pseudo())
end

bind_navigation('ALT + ')
for _, direction in ipairs({ 'left', 'right', 'up', 'down' }) do
    bind('ALT + ' .. direction, dsp.focus({ direction = direction }))
end
bind('SUPER + T', dsp.exec_cmd(terminal))
bind('SUPER + M', dsp.exit())
bind('ALT + E', dsp.exec_cmd('dolphin'))
bind('ALT + R', dsp.exec_cmd('rofi -show run'))
bind('ALT + Space', dsp.exec_cmd('rofi -show drun'))
bind('ALT + SHIFT + Q', dsp.exec_cmd('hyprlock'))
bind('ALT + S', dsp.workspace.toggle_special('magic'))
bind('ALT + SHIFT + S', dsp.window.move({ workspace = 'special:magic' }))
bind('ALT + mouse_down', dsp.focus({ workspace = 'e+1' }))
bind('ALT + mouse_up', dsp.focus({ workspace = 'e-1' }))
bind('SUPER + mouse:272', dsp.window.drag(), { mouse = true })
bind('SUPER + mouse:273', dsp.window.resize(), { mouse = true })
bind('ALT + SHIFT + left', dsp.workspace.move({ monitor = 'l' }))
bind('ALT + SHIFT + right', dsp.workspace.move({ monitor = 'r' }))

bind('ALT + SHIFT + semicolon', dsp.submap('service'))
hl.define_submap('service', function()
    bind('Escape', dsp.submap('reset'))
    bind('R', dsp.layout('togglesplit'))
    bind('F', dsp.window.float({ action = 'toggle' }))
    bind('BackSpace', dsp.window.close())
end)

bind('SUPER + Space', function()
    hl.config({ general = { col = { active_border = nav_border } } })
    hl.dispatch(dsp.submap('nav'))
end)
hl.define_submap('nav', function()
    local function exit_nav()
        hl.config({ general = { col = { active_border = active_border } } })
        hl.dispatch(dsp.submap('reset'))
    end
    bind('Escape', exit_nav)
    bind('Return', exit_nav)
    bind('CTRL + C', exit_nav)
    bind_navigation('')
    bind('S', dsp.layout('togglesplit'))
    bind('W', dsp.workspace.toggle_special('magic'))
    bind('N', dsp.focus({ workspace = 'e+1' }))
    bind('SHIFT + N', dsp.focus({ workspace = 'e-1' }))
    bind('CTRL + H', dsp.workspace.move({ monitor = 'l' }))
    bind('CTRL + L', dsp.workspace.move({ monitor = 'r' }))
    bind('O', dsp.exec_cmd(terminal))
end)

local repeating = { locked = true, repeating = true }
local locked = { locked = true }
bind('XF86AudioRaiseVolume', dsp.exec_cmd('wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+'), repeating)
bind('XF86AudioLowerVolume', dsp.exec_cmd('wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-'), repeating)
bind('XF86AudioMute', dsp.exec_cmd('wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle'), repeating)
bind('XF86AudioMicMute', dsp.exec_cmd('wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle'), repeating)
bind('XF86MonBrightnessUp', dsp.exec_cmd('brightnessctl -e4 -n2 set 5%+'), repeating)
bind('XF86MonBrightnessDown', dsp.exec_cmd('brightnessctl -e4 -n2 set 5%-'), repeating)
bind('XF86AudioNext', dsp.exec_cmd('playerctl next'), locked)
bind('XF86AudioPause', dsp.exec_cmd('playerctl play-pause'), locked)
bind('XF86AudioPlay', dsp.exec_cmd('playerctl play-pause'), locked)
bind('XF86AudioPrev', dsp.exec_cmd('playerctl previous'), locked)
bind('switch:on:Lid Switch', dsp.exec_cmd('systemctl suspend'), locked)
