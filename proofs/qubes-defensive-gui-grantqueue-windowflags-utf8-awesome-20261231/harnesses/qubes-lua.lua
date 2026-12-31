-- Runs the real qubes.lua.in with stand-ins for the awesome libraries.
-- usage: lua qubes-lua.lua PATH-TO-qubes.lua.in
-- Expected: base FAIL, fixed PASS.

local path = (arg and arg[1]) or QUBES_LUA_PATH

-- awful.client is a module table. Its "focus" field is a table of helper
-- functions without a "window" field, like in awesome.
package.preload['awful.client'] = function()
    return { focus = { byidx = function() end, history = {} } }
end
package.preload['gears.color'] = function()
    return {
        parse_color = function(colour)
            local r, g, b = colour:match('#(%x%x)(%x%x)(%x%x)')
            return tonumber(r, 16) / 255, tonumber(g, 16) / 255,
                tonumber(b, 16) / 255
        end,
    }
end
package.preload['gears.string'] = function()
    return {
        startswith = function(s, prefix) return s:sub(1, #prefix) == prefix end,
    }
end

local qubes = assert(loadfile(path))()

-- what the next xprop call prints and how it exits
local xprop_output, xprop_ok, xprop_code
local function fake_popen(cmd)
    return {
        read = function() return xprop_output end,
        close = function()
            if xprop_ok then return true, 'exit', 0 end
            return nil, 'exit', xprop_code
        end,
    }
end
io.popen = fake_popen

local work_output = '_QUBES_VMNAME = "work"\n_QUBES_LABEL = 3\n'
    .. '_QUBES_LABEL_COLOR = 12396327\n'
local dom0_output = '_QUBES_VMNAME:  not found.\n_QUBES_LABEL:  not found.\n'
    .. '_QUBES_LABEL_COLOR:  not found.\n'

local failed = false
local function run(name, fn)
    xprop_output, xprop_ok, xprop_code = work_output, true, 0
    local ok, err = pcall(fn)
    if ok then
        print('  PASS: ' .. name)
    else
        failed = true
        print('  FAIL: ' .. name .. ' ('
            .. tostring(err):gsub('^[^\n]-:%d+: ', '') .. ')')
    end
end

run('a new window that is not focused gets the unfocused color', function()
    local other = { window = 1 }
    local c = { window = 2 }
    client = { focus = other }
    qubes.manage(c)
    assert(c.border_color == c.qubes_label_color_unfocus,
        'border ' .. c.border_color .. ' is not the unfocused color '
        .. c.qubes_label_color_unfocus)
    assert(c.border_color ~= c.qubes_label_color_focus)
end)

run('the focused window gets the focused color', function()
    local c = { window = 2 }
    client = { focus = c }
    qubes.manage(c)
    assert(c.border_color == c.qubes_label_color_focus)
end)

run('a window gets the focused color while no window has the focus', function()
    local c = { window = 2 }
    client = { focus = nil }
    qubes.manage(c)
    assert(c.border_color == c.qubes_label_color_focus)
end)

run('the qube name and color come from xprop', function()
    local c = { window = 2 }
    client = { focus = nil }
    qubes.manage(c)
    assert(c.qubes_vmname == 'work', tostring(c.qubes_vmname))
    assert(c.qubes_label_color == '#bd2727', tostring(c.qubes_label_color))
end)

run('a window without Qubes properties is labeled dom0', function()
    local c = { window = 2 }
    client = { focus = nil }
    xprop_output = dom0_output
    qubes.manage(c)
    assert(c.qubes_vmname == 'dom0', tostring(c.qubes_vmname))
    assert(c.qubes_label_color == '#000000', tostring(c.qubes_label_color))
end)

run('a failing xprop is an error, not dom0', function()
    local c = { window = 2 }
    client = { focus = nil }
    xprop_output, xprop_ok, xprop_code = '', false, 1
    local ok = pcall(qubes.manage, c)
    assert(not ok, 'qubes.manage() accepted a failed xprop')
    assert(c.qubes_vmname == nil, 'window was labeled ' .. tostring(c.qubes_vmname))
end)

run('a command that cannot start is an error', function()
    local c = { window = 2 }
    client = { focus = nil }
    io.popen = function() return nil, 'no such file' end
    local ok = pcall(qubes.manage, c)
    io.popen = fake_popen
    assert(not ok)
end)

os.exit(failed and 1 or 0)
