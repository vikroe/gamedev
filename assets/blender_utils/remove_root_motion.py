import bpy

bone_name = "mixamorig:Hips"

for action in bpy.data.actions:
    for layer in action.layers:
        for strip in layer.strips:
            for channelbag in strip.channelbags:
                to_remove = [
                    fc for fc in channelbag.fcurves
                    if fc.data_path == f'pose.bones["{bone_name}"].location'
                ]
                for fc in to_remove:
                    channelbag.fcurves.remove(fc)
                    print(f"Removed location fcurve from action '{action.name}'")

print("Done.")