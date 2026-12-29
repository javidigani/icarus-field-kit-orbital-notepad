"""Runs the tests with the Lua inside `lupa` (pip install lupa)."""
import os, sys
from lupa.lua54 import LuaRuntime
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
for name in ("notes_test", "tasks_test", "store_test", "chat_test", "game_test"):
    LuaRuntime().execute(open(f"tests/{name}.lua", encoding="utf-8").read())
