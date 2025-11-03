#!/usr/bin/env lua

local lfs = require "lfs"

local use_luacov = false

local stats = {
    total_files = 0,
    passed_files = 0,
    failed_files = 0,
    total_assertions = 0,
    passed_assertions = 0,
    failed_assertions = 0,
    failures = {}
}

local original_assert = assert

local function create_tracked_assert()
    return function(condition, message, ...)
        stats.total_assertions = stats.total_assertions + 1
        if condition then
            stats.passed_assertions = stats.passed_assertions + 1
            return condition, message, ...
        else
            stats.failed_assertions = stats.failed_assertions + 1
            local info = debug.getinfo(2, "Sl")
            local file = info.short_src or "unknown"
            local line = info.currentline or 0
            local err_msg = message or "assertion failed"
            table.insert(stats.failures, {
                file = file,
                line = line,
                message = err_msg
            })
            error(err_msg, 2)
        end
    end
end

local original_os_exit = os.exit
local exit_intercepted = false

local function run_test_file(file_path)
    stats.total_files = stats.total_files + 1
    
    local assertions_before = stats.total_assertions
    local failures_before = stats.failed_assertions
    
    _G.assert = create_tracked_assert()
    
    exit_intercepted = false
    os.exit = function(code)
        exit_intercepted = true
        error("Test called os.exit(" .. tostring(code) .. ")", 2)
    end
    
    local success, err = pcall(dofile, file_path)
    
    os.exit = original_os_exit
    _G.assert = original_assert
    
    local assertions_in_file = stats.total_assertions - assertions_before
    local failures_in_file = stats.failed_assertions - failures_before
    
    if success then
        print("✓ " .. file_path .. " (" .. assertions_in_file .. " assertions)")
        stats.passed_files = stats.passed_files + 1
        return true
    else
        local err_str = tostring(err)
        if exit_intercepted then
            print("✗ " .. file_path .. " (" .. assertions_in_file .. " assertions, " .. failures_in_file .. " failed)")
            print("  " .. err_str)
        elseif not err_str:match("assertion failed") then
            print("✗ " .. file_path .. " (" .. assertions_in_file .. " assertions, " .. failures_in_file .. " failed)")
            print("  Error: " .. err_str)
        else
            print("✗ " .. file_path .. " (" .. assertions_in_file .. " assertions, " .. failures_in_file .. " failed)")
        end
        stats.failed_files = stats.failed_files + 1
        return false
    end
end

local function run_directory(dir)
    local files = {}
    for path in lfs.dir(dir) do
        local full_path = dir .. "/" .. path
        if path:find("%.lua$") and lfs.attributes(full_path, "mode") == "file" then
            table.insert(files, full_path)
        end
    end
    table.sort(files)
    
    for _, file in ipairs(files) do
        run_test_file(file)
    end
end

local function print_summary()
    print("\n" .. string.rep("=", 70))
    print("TEST SUMMARY")
    print(string.rep("=", 70))
    
    print(string.format("Files:      %d total, %d passed, %d failed",
        stats.total_files, stats.passed_files, stats.failed_files))
    print(string.format("Assertions: %d total, %d passed, %d failed",
        stats.total_assertions, stats.passed_assertions, stats.failed_assertions))
    
    if #stats.failures > 0 then
        print("\n" .. string.rep("-", 70))
        print("FAILURES:")
        print(string.rep("-", 70))
        for i, failure in ipairs(stats.failures) do
            print(string.format("%d) %s:%d", i, failure.file, failure.line))
            print("   " .. failure.message)
        end
    end
    
    print(string.rep("=", 70))
    
    if use_luacov then
        print("\nCoverage data written to luacov.stats.out")
        print("Run 'luacov' to generate coverage report")
    end
    
    if stats.failed_files > 0 or stats.failed_assertions > 0 then
        print("\nRESULT: ✗ FAILED")
        os.exit(1)
    else
        print("\nRESULT: ✓ ALL TESTS PASSED")
        os.exit(0)
    end
end

local directories = {}

for _, argument in ipairs(arg) do
    if argument == "--help" then
        print("Usage: lua test-runner.lua [--coverage] [<dir>]...")
        print("  --coverage    Enable code coverage tracking with LuaCov")
        print("Example: lua test-runner.lua --coverage tests")
        os.exit(0)
    elseif argument == "--coverage" then
        use_luacov = true
    else
        table.insert(directories, argument)
    end
end

if use_luacov then
    require("luacov")
    print("Code coverage tracking enabled\n")
end

if #directories == 0 then
    directories = {"tests"}
end

print("Running tests with detailed tracking...\n")

for _, dir in ipairs(directories) do
    print("Testing directory: " .. dir)
    print(string.rep("-", 70))
    run_directory(dir)
end

print_summary()

