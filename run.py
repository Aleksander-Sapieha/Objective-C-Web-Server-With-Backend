#!/usr/bin/env python3

import subprocess

subprocess.run(["mkdir", "-p", "build"])
subprocess.run([
    "gcc", 
    "src/server.m", 
    "src/web.m", 
    "src/backend.m", 
    "src/database.m",
    "-o", 
    "build/server", 
    "-lobjc", 
    "-lsqlite3",
    "-I", 
    "src/include"
])
subprocess.run(["cp", "-r", "src/www", "build/"])
subprocess.run(["./server"], cwd="build")