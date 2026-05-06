import std/unittest
import std/options
import std/os except getTempDir, fileExists, dirExists

import pytempfile
import pkg/posixos
template fileExists(f): bool = posixos.path.isfile(f)
template dirExists(f): bool = posixos.path.isdir(f)
template skipUnless(cond, body) =
  when not cond: skip()
  else: body

suite "pytempfile public API":
  test "constants and prefix API":
    check TMP_MAX == 10000
    check templ == "tmp"
    check gettempprefix() == templ

  test "tempdir and gettempdir":
    let original = tempdir
    let manual = getCurrentDir()
    tempdir = manual
    check gettempdir() == manual
    tempdir = original

  test "mktemp and mkdtemp return available names":
    let d = gettempdir()
    let filePath = mktemp(suffix=".txt", prefix="ptf_", dir=d)
    check filePath.len > 0
    check not fileExists(filePath)
    check filePath.parentDir == d

    let dirPath = mkdtemp(suffix="_dir", prefix="ptd_", dir=d)
    check dirPath.len > 0
    check not dirExists(dirPath)
    check dirPath.parentDir == d

  test "string to option converter":
    let opt: Option[string] = "abc"
    check opt.isSome
    check opt.get() == "abc"

  test "NamedTemporaryFile wrapper operations": skipUnless declared(NamedTemporaryFile):
    var f = NamedTemporaryFile("w+t", prefix="ntf_", suffix=".log")
    check fileExists(f.name)
    f.write("line1\nline2")
    f.flush()
    let pos = f.tell()
    check pos > 0
    f.seek(0)
    check f.readline() == "line1\n"
    check f.read() == "line2"
    let path = f.name
    f.close()
    check not fileExists(path)


  test "TemporaryDirectory lifecycle":
    var d = TemporaryDirectory(prefix="td_", suffix="_s")
    check dirExists(d.name)
    let entered = d.enter()
    check $entered == d.name
    d.exit()
    check not dirExists(d.name)

  test "TemporaryDirectory close and destroy":
    var d1 = TemporaryDirectory(prefix="tdc_")
    let p1 = d1.name
    d1.close()
    check not dirExists(p1)

    var d2 = TemporaryDirectory(prefix="tdd_")
    let p2 = d2.name
    `=destroy`(d2)
    check not dirExists(p2)
