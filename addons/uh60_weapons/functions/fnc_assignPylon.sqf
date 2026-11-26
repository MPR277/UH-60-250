#include "..\script_component.hpp"
/*
 * Author: Ampersand
 * Assign pylon.
 *
 * Arguments:
 * 0: Vehicle <OBJECT>
 * 1: Turret Path <ARRAY>
 * 2: Magazine Classname <STRING>
 * 3: Number of rounds <NUMBER>
 * 4: Pylon Index <NUMBER>
 *
 * Return Value:
 * None
 *
 * Example:
 * [cameraOn, [0], "VTX_M230_Chaingun_L",298, 1] call vtx_uh60_weapons_fnc_assignPylon
 *
 * Public: No
 */

params ["_vehicle", "_turretPath", "_magazineClass", "_numRounds", "_pylon"];
TRACE_5("assignPylon",_vehicle,_turretPath,_magazineClass,_numRounds,_pylon);

if (!alive _vehicle) exitWith {WARNING("vehicle dead/null");};

if (isServer) then {
  // Handing a pylon to another seat touches up to three machines: the turret that
  // loses the weapon, the turret that gains it (turret weapons are local to the
  // turret owner) and the vehicle owner (setPylonLoadout). Sending it only to the
  // new owner left the weapon on the old seat, so the button did nothing - run it
  // on every one of them. setPylonLoadout (forced) and setAmmoOnPylon are absolute,
  // so applying them more than once is harmless.
  private _pylonInfo = (getAllPylonsInfo _vehicle) select {(_x # 0) == _pylon};
  if (_pylonInfo isEqualTo []) exitWith {WARNING_1("no pylon %1",_pylon);};
  private _currentTurret = _pylonInfo # 0 # 2;

  private _seatOwner = {
    params ["_path"];
    if (_path isEqualTo [] || {_path isEqualTo [-1]}) exitWith {owner _vehicle};
    private _id = _vehicle turretOwner _path;
    if (_id == 0) then {owner _vehicle} else {_id}
  };

  private _targets = [owner _vehicle, [_currentTurret] call _seatOwner, [_turretPath] call _seatOwner];
  _targets = (_targets arrayIntersect _targets) select {_x > 0};

  if (_targets isEqualTo []) then {
    // Singleplayer / no network owner: everything is local here
    _this call FUNC(assignPylonLocal);
  } else {
    {
      [QGVAR(assignPylonLocalEH), _this, _x] call CBA_fnc_ownerEvent;
    } forEach _targets;
  };
} else {
  [QGVAR(assignPylonEH), _this] call CBA_fnc_serverEvent;
};
