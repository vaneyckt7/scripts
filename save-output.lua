-- Save the output of a DFHack command to a new text file

local args = {...}
local filename = table.remove(args, 1)

if #args == 0 or filename == '-h' or filename == '--help' then
    print(dfhack.script_help())
    return
end

-- check with io.open, not dfhack.filesystem.exists: on Windows the two read a name with an accent differently
local file, err, errno = io.open(filename)
if file then
    file:close()
    qerror(('"%s" already exists. Please choose another name.'):format(filename))
end
-- open the file first, so a bad name is reported before the command changes anything
if errno == 2 then -- no such file
    file, err = io.open(filename, 'w')
end
if not file then
    qerror('Could not create file: ' .. err)
end

local output, status = dfhack.run_command_silent(table.unpack(args))
local saved = status == CR_OK and file:write(output)
-- the last part of the output is only written when the file is closed
saved = file:close() and saved

if not saved then
    os.remove(filename)
    dfhack.printerr(output)
    qerror(status == CR_OK and ('Could not write to "%s"'):format(filename) or
        ('Nothing saved, the command failed: %s'):format(table.concat(args, ' ')))
end

print(('Saved the output to "%s"'):format(filename))
