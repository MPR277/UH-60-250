#include "script_component.hpp"
// pilotCamera
// zoomIn, zoomOut
// cameraVisionMode
// AimDown, AimLeft, AimRight, AimUp
// vtx_uh60_flir_fnc_perFrame

params ["_vehicle", "_frameTime"];

private _inFullScreenCam = (vtx_uh60_flir_isInScriptedCamera || cameraView == "GUNNER");

// With a player copilot seated, the camera is the copilot's: the pilot still sees
// it (MFD and fullscreen) but cannot move it. Read fresh every frame so it lifts
// the moment the copilot seat empties or an AI takes it. Checked by
// fnc_handleSlew, fnc_setStabilization and the slew-to keys
vtx_uh60_flir_pilotControlBlocked = (driver _vehicle == player) && {isPlayer (_vehicle turretUnit [0])};

// The pilot's fullscreen is the ENGINE's pilot-camera view, which keeps its own
// aim and restores it on entry - discarding every move the copilot synced in
// meanwhile, so the camera snapped back to where the pilot last left it. Track
// the live aim while out of that view; the cameraView handler in fnc_setup puts
// it back on entry
if (cameraView != "GUNNER") then {
  vtx_uh60_flir_lastOutOfViewDir = getPilotCameraDirection _vehicle;
};
if (
    _inFullScreenCam &&
    (_vehicle getHitPointDamage "FlirHit") > 0.5
  ) then {
  vtx_uh60_flir_fnc_grain ppEffectEnable true;
} else {
  vtx_uh60_flir_fnc_grain ppEffectEnable false;
};
vtx_uh60_flir_fnc_grain ppEffectCommit 0;

if (!vtx_uh60_flir_isPipHidden || {_inFullScreenCam}) then {
  [_vehicle] call vtx_uh60_flir_fnc_handleKeyInputs;
  [_vehicle] call vtx_uh60_flir_fnc_handleSlew;
};

if (getUserMFDValue _vehicle select USERMFDV_LST_MODE > 0) then {
  _this call vtx_uh60_flir_fnc_laserTrack;
};

private _flirStowed = _vehicle getVariable ["vtx_uh60_flir_stowed", true];
vtx_uh60_flir_blackColor ppEffectEnable (_flirStowed && _inFullScreenCam);
vtx_uh60_flir_blackColor ppEffectCommit 0;
if (_inFullScreenCam && _flirStowed) then {
    hint "Your FLIR payload is stowed, use the MFD to enable your FLIR payload.";
};

if (_vehicle getVariable ["vtx_uh60_flir_stowed", true]) then {
    _vehicle setPilotCameraTarget objNull;
    _vehicle setPilotCameraRotation [
      rad (180),
      rad (80)
    ];
};

private _bootTime = _vehicle getVariable ["vtx_uh60_flir_boot_time", -1];
if (_bootTime > -1) then {
  private _timeRemaining = (_bootTime + 25) - cba_missionTime;
  if (_timeRemaining > 0) then {
    private _slewProgress = _timeRemaining / 5;
    // systemChat str ["DEPLOYING", _timeRemaining, _slewProgress];
    _vehicle setPilotCameraTarget objNull;
    _vehicle setPilotCameraRotation [
      rad (_slewProgress * 180),
      rad (0)
    ];
  };
};

// Blocked pilot in fullscreen: that view is the ENGINE's, which aims with the
// mouse before any script runs - put the aim back every frame. Free camera only
// (locks are re-asserted by fnc_handleSlew), and not while something else is
// legitimately driving it: stow, boot deploy, LST scan. Everywhere else keep
// the hold point on the live aim; fnc_syncPilotCamera also refreshes it as the
// copilot's moves arrive
private _booting = _bootTime > -1 && {(_bootTime + 25) - cba_missionTime > 0};
if (
  vtx_uh60_flir_pilotControlBlocked && {cameraView == "GUNNER"}
  && {!_flirStowed} && {!_booting}
  && {getUserMFDValue _vehicle select USERMFDV_LST_MODE <= 0}
  && {!(vtx_uh60_flir_pilotCameraTarget param [0, false])}
  && {!isNil "vtx_uh60_flir_heldDir"}
) then {
  _vehicle setPilotCameraDirection vtx_uh60_flir_heldDir;
} else {
  vtx_uh60_flir_heldDir = getPilotCameraDirection _vehicle;
};

// Skip the camera/overlay updates only when NO FLIR view is on screen.
if (vtx_uh60_flir_isPipHidden && {!_inFullScreenCam}) exitWith {};

[_vehicle] call vtx_uh60_flir_fnc_updateCamera;
_this call vtx_uh60_flir_fnc_updateUIValues;

