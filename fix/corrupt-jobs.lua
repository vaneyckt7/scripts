-- Deletes corrupted jobs from affected units and frees items from hauling jobs that lost their worker
--@module = true

local utils = require('utils')

local GLOBAL_KEY = 'corrupt-jobs'

-- a job that names a worker is not offered to anyone else, so when that worker is not on it, it stays forever
local function is_orphaned_hauling_job(job)
    if job.job_type ~= df.job_type.StoreOwnedItem and
        df.job_type.attrs[job.job_type].type ~= df.job_type_class.Hauling
    then
        return false
    end
    local worker_ref = dfhack.job.getGeneralRef(job, df.general_ref_type.UNIT_WORKER)
    if not worker_ref then return false end
    local worker = worker_ref:getUnit()
    return not worker or dfhack.units.isDead(worker) or worker.job.current_job ~= job
end

local function release_worker(job)
    for idx, ref in ipairs(job.general_refs) do
        if ref:getType() == df.general_ref_type.UNIT_WORKER then
            dfhack.job.disconnectJobGeneralRef(job, ref)
            job.general_refs:erase(idx)
            ref:delete()
            return
        end
    end
end

local function fix_orphaned_hauling_jobs()
    -- removing a job frees its list entry, so find them all first
    local jobs = {}
    for _, job in utils.listpairs(df.global.world.jobs.list) do
        if is_orphaned_hauling_job(job) then
            table.insert(jobs, job)
        end
    end

    for _, job in ipairs(jobs) do
        -- removing a job clears the current job of the worker it names, even if that worker is on another job by now
        release_worker(job)
        -- an item is only marked for trade by having this job, so keep the job; the game makes the others again
        if job.job_type ~= df.job_type.BringItemToDepot then
            dfhack.job.removeJob(job)
        end
    end

    if #jobs > 0 then
        print(('fixed %d hauling job(s) that lost their worker'):format(#jobs))
    end
end

function remove_bad_jobs()
    local count = 0

    for _, unit in ipairs(df.global.world.units.active) do
        if unit.job.current_job and unit.job.current_job.id == -1 then
            unit.job.current_job = nil
            count = count + 1
        end
    end

    if count > 0 then
        print(('removed %d corrupted job(s) from affected units'):format(count))
    end

    if dfhack.world.isFortressMode() then
        fix_orphaned_hauling_jobs()
    end
end

dfhack.onStateChange[GLOBAL_KEY] = function(sc)
    if sc == SC_MAP_LOADED then
        remove_bad_jobs()
    end
end

if dfhack_flags.module then
    return
end

-- allow the player to run it manually if they want to
remove_bad_jobs()
