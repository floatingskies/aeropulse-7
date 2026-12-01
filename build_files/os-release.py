#!/usr/bin/env python

import os

lines = []
def get_key(key: str):
    return next(i for i in lines if key in i).split("=")[1].replace("\n", "").replace("\"", "")

def edit_key(key: str, val: str | int):
    dex = lines.index(next(i for i in lines if key in i))
    lines[dex] = f"{key}={f'\"{val}\"' if type(val) == str else val}\n"

def set_key(key: str, val: str | int):
    try:
        edit_key(key, val)
    except StopIteration:
        lines.append(f"{key}={f'\"{val}\"' if type(val) == str else val}\n")

with open("/etc/os-release", "r") as file:
    lines = file.readlines()
    edit_key("NAME", "Aeropulse 7" + (": Gamer Edition" if os.getenv("GAMER") == "1" else ""))
    edit_key("PRETTY_NAME", get_key("NAME") + " " + get_key("VERSION"))
    # this is our own name for it, the Kinoite 7 base should stay visible
    set_key("VARIANT", "Aeropulse 7 (based on Kinoite 7)")
    set_key("VARIANT_ID", "aeropulse7")
    set_key("DEFAULT_HOSTNAME", "aeropulse7")
    set_key("HOME_URL", "https://github.com/arikcnovais/aeroium")
    set_key("DOCUMENTATION_URL", "https://github.com/arikcnovais/aeroium#readme")

with open("/etc/os-release", "w") as file:
    file.write("".join(lines))
