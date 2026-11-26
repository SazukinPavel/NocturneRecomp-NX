// nocturnerecomp: the Switch's face buttons follow what is on screen.
//
// The Xbox front end (title, main menu, settings, the randomizer pages) and the
// Xbox pause menu take them by letter, as every Switch game does: A accepts, B
// goes back, + is Start. The PS1 game (file select, play, its own menus) takes
// them by position, as it was laid out for the PlayStation pad and then the
// Xbox one: the bottom button (B) jumps and the left one (Y) attacks.
//
// game_state.h tells the two apart: the app's current state is the front end
// at the title and main menu, and its in-game latch is up while the pause menu
// (or a screen opened from it) is.
#include "platform/switch_controls.h"

#include "core/game_state.h"

#include <rex/platform.h>

#if REX_PLATFORM_SWITCH
#include <rex/input/switch/switch_input_driver.h>
#endif

namespace nocturne {

void UpdateSwitchControls(const uint8_t* base) {
#if REX_PLATFORM_SWITCH
  if (base == nullptr)
    return;
  bool menu = InFrontEnd(base);
  if (!menu && GameRunning(base)) {
    const uint32_t latch = InGameLatchAddress(base);
    menu = latch != 0 && base[latch] != 0;
  }
  const bool play = !menu && GameRunning(base);
  rex::input::nx::SetFaceLayoutHint(play ? rex::input::nx::FaceLayout::kPosition
                                         : rex::input::nx::FaceLayout::kLetter);
#else
  (void)base;
#endif
}

}  // namespace nocturne
