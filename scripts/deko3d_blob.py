"""SPIR-V -> Deko3DShaderBlob, shared by gen-deko3d-shaders.py (the renderer's
own shaders) and gen-guest-shaders.py --deko3d (the guest's).

The blob is what plume_deko3d's createShader reads: a 16-byte header (magic
"BDK3", DkStage, GLSL size, DKSH size), then the GLSL uam takes, then the DKSH
of the default variant when a host uam is given (ext/nx/uam built for the host:
the same compiler the console carries). Without it the console compiles the
shader at first use, which for the CRT filter took minutes on a Tegra X1 and
left the screen black at start-up.
"""
import os
import struct
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import deko3d_glsl  # noqa: E402

MAGIC = 0x334B4442  # "BDK3"
# DkStage, and deko3d_glsl's stage names.
DK_STAGE = {'vert': 0, 'geom': 3, 'frag': 4, 'comp': 5}

# NocturneRecomp's descriptor layouts (src/gpu/native_renderer_draw.cpp):
# - its own shaders: one set, texture at binding 0, samplers from binding 1;
# - the guest's: textures in set 0 and samplers in set 1, each from binding 0,
#   and the constant buffers as root descriptors in register space 2.
HOST_LAYOUT = dict(image_first={}, sampler_first={0: 1}, root_space=None)
GUEST_LAYOUT = dict(image_first={0: 0}, sampler_first={1: 0}, root_space=2)


class Error(Exception):
    pass


def spirv_to_blob(spirv, stage, layout, spirv_cross='spirv-cross', uam=None):
    with tempfile.TemporaryDirectory() as tmp:
        path = os.path.join(tmp, 'shader.spv')
        with open(path, 'wb') as f:
            f.write(spirv)
        r = subprocess.run([spirv_cross, path, '--version', '460', '--vulkan-semantics',
                            '--relax-nan-checks'], capture_output=True, text=True)
        if r.returncode != 0:
            raise Error('spirv-cross: ' + r.stderr.strip())
    try:
        glsl, _ = deko3d_glsl.convert(r.stdout, stage, {}, 'ids', layout['image_first'],
                                      layout['sampler_first'], layout['root_space'])
    except deko3d_glsl.Unsupported as e:
        raise Error(str(e))
    text = glsl.encode('utf-8')
    dksh = compile_dksh(glsl, stage, uam) if uam else b''
    return struct.pack('<4I', MAGIC, DK_STAGE[stage], len(text), len(dksh)) + text + dksh


def compile_dksh(glsl, stage, uam):
    with tempfile.TemporaryDirectory() as tmp:
        src = os.path.join(tmp, 'shader.glsl')
        out = os.path.join(tmp, 'shader.dksh')
        with open(src, 'w', encoding='utf-8', newline='\n') as f:
            f.write(glsl)
        r = subprocess.run([uam, '-s', stage, '-o', out, src], capture_output=True, text=True)
        if r.returncode != 0 or not os.path.exists(out):
            raise Error('uam: ' + (r.stdout + r.stderr).strip())
        with open(out, 'rb') as f:
            return f.read()
