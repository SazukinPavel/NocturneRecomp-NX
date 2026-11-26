// nocturnerecomp: the Switch's face buttons, by letter in the Xbox menus and by
// position in play. See switch_controls.cpp.
#pragma once

#include <cstdint>

namespace nocturne {

// Once a guest frame, with the guest memory base. Does nothing off the Switch.
void UpdateSwitchControls(const uint8_t* base);

}  // namespace nocturne
