local prefix = 'ctrl+a>'

rex.bind(prefix .. 'r', 'session.rename')
rex.bind(prefix .. 'shift+a', 'client.tab.rename')
rex.bind(prefix .. 'z', 'pane.zoom')
rex.bind(prefix .. 'ctrl+a', 'pane.send_key', { key = 'ctrl+a' })
rex.bind(prefix .. 's', 'session.switch')
rex.bind(prefix .. 'n', 'client.tab.next')
rex.bind(prefix .. 'p', 'client.tab.previous')
rex.bind(prefix .. 'shift+[Backslash]', 'pane.split', { direction = 'right' })
rex.bind(prefix .. '-', 'pane.split', { direction = 'down' })

local directions = { h = 'left', j = 'down', k = 'up', l = 'right' }
for key, direction in pairs(directions) do
    rex.bind(prefix .. key, 'pane.focus', { direction = direction, wrap = false })
    rex.bind(prefix .. 'shift+' .. key, 'pane.resize', { direction = direction, amount = 5 })
end
