-- turn possessed moods into secretive moods, which grant skill experience
--@module = true

function unpossess()
    for _,unit in ipairs(dfhack.units.getCitizens()) do
        if unit.mood == df.mood_type.Possessed then
            unit.mood = df.mood_type.Secretive
            unit.mood_copy = df.mood_type.Secretive
            print(('%s is no longer possessed and is now in a secretive mood.'):format(
                dfhack.df2console(dfhack.units.getReadableName(unit))))
        end
    end
end

if dfhack_flags.module then
    return
end

if #{...} > 0 then
    print(dfhack.script_help())
    return
end

if not dfhack.world.isFortressMode() or not dfhack.isMapLoaded() then
    qerror('unpossess requires a loaded fortress map')
end

unpossess()
