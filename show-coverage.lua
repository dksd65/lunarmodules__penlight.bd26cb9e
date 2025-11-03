#!/usr/bin/env lua

if not io.open("luacov.stats.out", "r") then
    print("Error: No coverage data found.")
    print("\nRun tests with coverage first:")
    print("  busted --coverage")
    print("  lua test-runner.lua --coverage tests")
    os.exit(1)
end

print("Generating coverage report...")
os.execute("luacov > /dev/null 2>&1")

local report = io.open("luacov.report.out", "r")
if not report then
    print("Error: Could not open luacov.report.out")
    os.exit(1)
end

local files = {}
local in_summary = false

for line in report:lines() do
    if line:match("^Summary") then
        in_summary = true
    elseif in_summary and line:match("^File") then
        -- Skip header
    elseif in_summary and line:match("^[-=]") then
        -- Skip separators
    elseif in_summary and line:match("%S") then
        local file, hit, miss, coverage = line:match("([^%s]+)%s+(%d+)%s+(%d+)%s+([%d.]+)%%")
        if file and file:match("^lua/pl/") then
            table.insert(files, {
                name = file,
                hit = tonumber(hit),
                miss = tonumber(miss),
                coverage = tonumber(coverage)
            })
        end
    end
end

report:close()

if #files == 0 then
    print("\nNo Penlight files found in coverage report.")
    print("This might mean the tests didn't execute any Penlight code with coverage enabled.")
    os.exit(1)
end

table.sort(files, function(a, b) return a.coverage > b.coverage end)

print("\n" .. string.rep("=", 76))
print("PENLIGHT CODE COVERAGE")
print(string.rep("=", 76))
print(string.format("%-45s %8s %8s %10s", "File", "Hit", "Miss", "Coverage"))
print(string.rep("-", 76))

local total_hit, total_miss = 0, 0

for _, f in ipairs(files) do
    local short_name = f.name:gsub("^lua/pl/", "")
    print(string.format("%-45s %8d %8d %9.2f%%", short_name, f.hit, f.miss, f.coverage))
    total_hit = total_hit + f.hit
    total_miss = total_miss + f.miss
end

local total_coverage = total_hit / (total_hit + total_miss) * 100

print(string.rep("=", 76))
print(string.format("%-45s %8d %8d %9.2f%%", "TOTAL", total_hit, total_miss, total_coverage))
print(string.rep("=", 76))

print("\nFull report: cat luacov.report.out")
print("Coverage data: luacov.stats.out")

