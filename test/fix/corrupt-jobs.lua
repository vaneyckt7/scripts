config.target = 'fix/corrupt-jobs'

local corrupt_jobs = reqscript('fix/corrupt-jobs')

-- worker: nil means that the job names no worker, false that the worker it names no longer exists
local function mock_job(id, job_type, worker)
    local refs = {}
    if worker ~= nil then
        refs[1] = {
            getType=function() return df.general_ref_type.UNIT_WORKER end,
            getUnit=function() return worker or nil end,
            delete=mock.func(),
        }
    end
    refs.erase = table.remove
    return {id=id, job_type=df.job_type[job_type], general_refs=refs}
end

local function removed_jobs(jobs, is_fort)
    local list = {}
    local link = list
    for _, job in ipairs(jobs) do
        link.next = {item=job}
        link = link.next
    end
    local mock_df = setmetatable({global={world={units={active={}}, jobs={list=list}}}}, {__index=df})
    local mock_job_module = {
        getGeneralRef=function(job) return job.general_refs[1] end,
        disconnectJobGeneralRef=function(job, ref)
            local worker = ref:getUnit()
            if worker and worker.job.current_job == job then worker.job.current_job = nil end
        end,
        removeJob=mock.func(),
    }
    mock.patch({
        {corrupt_jobs, 'df', mock_df},
        {corrupt_jobs, 'print', mock.func()},
        {corrupt_jobs.dfhack, 'job', mock_job_module},
        {corrupt_jobs.dfhack.units, 'isDead', function(unit) return unit.dead end},
        {corrupt_jobs.dfhack.world, 'isFortressMode', function() return is_fort end},
    }, corrupt_jobs.remove_bad_jobs)
    local ids = {}
    for _, args in ipairs(mock_job_module.removeJob.call_args) do
        table.insert(ids, args[1].id)
    end
    return ids
end

function test.removes_only_hauling_jobs_that_lost_their_worker()
    local busy, dead = {job={}}, {dead=true, job={}}
    local worked_on = mock_job(1, 'StoreItemInStockpile', busy)
    busy.job.current_job = worked_on
    local worker_on_other_job = mock_job(4, 'StoreItemInBarrel', busy)
    local worker_dead = mock_job(5, 'StoreOwnedItem', dead)
    dead.job.current_job = worker_dead
    local trade_job = mock_job(8, 'BringItemToDepot', {job={}})
    local jobs = {
        worked_on,
        mock_job(2, 'StoreItemInStockpile'),
        mock_job(3, 'StoreItemInBin', {job={}}),
        worker_on_other_job,
        worker_dead,
        mock_job(6, 'StoreItemInStockpile', false),
        mock_job(7, 'MakeCrafts', {job={}}),
        trade_job,
    }
    expect.table_eq({}, removed_jobs(jobs, false))
    expect.table_eq({3, 4, 5, 6}, removed_jobs(jobs, true))
    -- the game must not take the worker off the other job
    expect.eq(0, #worker_on_other_job.general_refs)
    expect.eq(1, #worked_on.general_refs)
    expect.nil_(dead.job.current_job)
    -- without this job the item would no longer be marked for trade
    expect.eq(0, #trade_job.general_refs)
end
