#!/usr/bin/env python3
"""Runs tests/run.lua under Lua 5.1 (via lupa). Needs: pip install lupa"""
import os
import sys

try:
    from lupa.lua51 import LuaRuntime
except ImportError:
    sys.exit("lupa with Lua 5.1 is required: pip install lupa")

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(root)  # the tests load the addon files relative to the addon folder

lua = LuaRuntime(unpack_returned_tuples=True)
try:
    lua.execute('dofile("tests/run.lua")')
except Exception as exc:  # a failed test raises from Lua
    print("FAILED:", exc)
    sys.exit(1)
