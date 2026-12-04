# The Final Form's skull shell (playtime mask 43): runs tools/blender/mask_final_form.py with FINAL_FORM=skull, so
# tools/blender/mask_bake.py final_form_skull bakes that form's game mesh into assets/masks/final_form_skull.
# Dependencies: tools/blender/mask_final_form.py.
import os

os.environ["FINAL_FORM"] = "skull"
_src = os.path.join(os.path.dirname(os.path.abspath(__file__)), "mask_final_form.py")
exec(compile(open(_src).read(), _src, "exec"))
