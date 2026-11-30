/*
 * vtx_uh60_cas_fnc_updateAdvisories
 *
 * handles occasional updates of the caution system
 *
 * params (array)[(object) vehicle]
 */

params ["_vehicle"];

#define ADVISORY(MESSAGE,CONDITION) \
    if(CONDITION) then { \
        [_vehicle, MESSAGE, {CONDITION}, false, true] call vtx_uh60_cas_fnc_registerCautionAdvisory; \
    };

//HeliSim on-ground, from the owner (USERMFDV_ONGROUND 105)
ADVISORY("WOW",(((getUserMFDValue (_this # 0)) # 105) > 0.5))

// Written out - the comma in getVariable's default would split the macro arguments
if (_vehicle getVariable ["bmkhs_apuOn", false]) then {
    [_vehicle, "APU ON", {(_this # 0) getVariable ["bmkhs_apuOn", false]}, false, true] call vtx_uh60_cas_fnc_registerCautionAdvisory;
};
if ((_vehicle getVariable ["bmkhs_apuGen", 0]) >= 1) then {
    [_vehicle, "APU GEN ON", {((_this # 0) getVariable ["bmkhs_apuGen", 0]) >= 1}, false, true] call vtx_uh60_cas_fnc_registerCautionAdvisory;
};

ADVISORY("BOOST PUMP 1 ON",((_this # 0) animationPhase "Switch_fuelboostpump1" == 0))
ADVISORY("BOOST PUMP 2 ON",((_this # 0) animationPhase "Switch_fuelboostpump2" == 0))

// Pilot's flares, whichever flare magazine is loaded (vtx_160Rnd, or a vanilla
// 60/120 a mission added) - the most rounds in any one of them
#define FLARES(VEH) (selectMax ([0] + ((magazinesAllTurrets (VEH)) select {((_x # 1) isEqualTo [-1]) && {"cmflare" in toLowerANSI (_x # 0)}} apply {_x # 2})))
if (FLARES(_this # 0) < 30 && FLARES(_this # 0) > 0) then {
    [_vehicle, "FLARE LOW", {FLARES(_this # 0) < 30 && FLARES(_this # 0) > 0}, false, true] call vtx_uh60_cas_fnc_registerCautionAdvisory;
};
if (FLARES(_this # 0) == 0) then {
    [_vehicle, "FLARE OUT", {FLARES(_this # 0) == 0}, false, true] call vtx_uh60_cas_fnc_registerCautionAdvisory;
};

ADVISORY("LANDING LIGHT ON",(vtx_uh60_misc_landingLightOn))

ADVISORY("LRD LASE DES",(!(isNull (laserTarget _vehicle))))

[_vehicle, true] call vtx_uh60_cas_fnc_clearCautionsList;
