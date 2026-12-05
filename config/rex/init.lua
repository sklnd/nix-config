local prefix = 'ctrl+a>'

rex.bind(prefix .. 'r', 'session.rename')
rex.bind(prefix .. 'shift+[Backslash]', 'pane.split', { direction = 'right' })
rex.bind(prefix .. '-', 'pane.split', { direction = 'down' })

local directions = { h = 'left', j = 'down', k = 'up', l = 'right' }
for key, direction in pairs(directions) do
    rex.bind(prefix .. key, 'pane.focus', { direction = direction, wrap = false })
    rex.bind(prefix .. 'shift+' .. key, 'pane.resize', { direction = direction, amount = 5 })
end
