# AGENTS

## Local Godot CLI
You can use `godot` for the default godot installation and `godot_console` for the console executable from PATH.

The godot_console is better for your use case as it lets you see 

Common run command:
`godot_console --headless --path . --quit-after 300`

To run tests you need to run godot 
`godot_console -d -s addons/gut/gut_cmdln.gd -gconfig='./test/gutconf.json' -gexit`
if needed search [gut docs](https://gut.readthedocs.io/en/v9.5.0/Command-Line.html).

Before you submit any code, run `gdlint .` on it and use `gdformat .`

## General notes
Never hallucinate. Use godot documentation for the stable version to compare against.

If I want you to look at files from addons always ask form confirmation.