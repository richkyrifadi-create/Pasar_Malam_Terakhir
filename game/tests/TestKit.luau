--!nocheck
-- TestKit: framework tes mini untuk modul murni. Dijalankan oleh runner Luau (lihat tests/README.md).
local TestKit = { passed = 0, failed = 0 }

function TestKit.test(name, fn)
	local ok, err = pcall(fn)
	if ok then
		TestKit.passed += 1
		print("  PASS  " .. name)
	else
		TestKit.failed += 1
		print("  FAIL  " .. name .. "\n        " .. tostring(err))
	end
end

function TestKit.eq(actual, expected, msg)
	if actual ~= expected then
		error(("%s: diharapkan %s, didapat %s"):format(msg or "eq", tostring(expected), tostring(actual)), 2)
	end
end

function TestKit.truthy(v, msg)
	if not v then
		error((msg or "truthy") .. ": nilai false/nil", 2)
	end
end

function TestKit.finish(suite)
	print(("%s: %d lulus, %d gagal"):format(suite, TestKit.passed, TestKit.failed))
	if TestKit.failed > 0 then
		error("ADA TES GAGAL")
	end
end

return TestKit
