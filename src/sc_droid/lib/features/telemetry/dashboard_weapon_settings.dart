import 'package:material_ui/material_ui.dart';

import '../../generated/sc/game/telemetry/v1/types.pb.dart';

typedef WeaponSettingSpec = ({
  String label,
  String paletteLabel,
  IconData icon,
  bool Function(WeaponsSettings) read,
  String enableAction,
  String disableAction,
});

final dashboardWeaponSettings = Map<String, WeaponSettingSpec>.unmodifiable(
  <String, WeaponSettingSpec>{
    'weapon-gimbals': (
      label: 'GIMBALS LOCKED',
      paletteLabel: 'gimbals_locked',
      icon: Icons.control_camera,
      read: (s) => s.gimbalsLocked,
      enableAction: 'v_weapon_gimbals_state_set_locked',
      disableAction: 'v_weapon_gimbals_state_set_unlocked',
    ),
    'weapon-staggered': (
      label: 'STAGGERED FIRE',
      paletteLabel: 'staggered_fire',
      icon: Icons.format_list_numbered,
      read: (s) => s.staggeredFire,
      enableAction: 'v_weapon_staggered_fire_on',
      disableAction: 'v_weapon_staggered_fire_off',
    ),
    'weapon-magnified-ui': (
      label: 'MAGNIFIED UI',
      paletteLabel: 'magnified_ui',
      icon: Icons.zoom_in,
      read: (s) => s.magnifiedUi,
      enableAction: 'v_weapon_ui_scale_on',
      disableAction: 'v_weapon_ui_scale_off',
    ),
    'weapon-precision-lines': (
      label: 'SHOW PRECISION LINES',
      paletteLabel: 'precision_lines',
      icon: Icons.straighten,
      read: (s) => s.precisionLines,
      enableAction: 'v_weapon_pip_prec_line_on',
      disableAction: 'v_weapon_pip_prec_line_off',
    ),
    'weapon-lag-pips': (
      label: 'SHOW LAG PIPS',
      paletteLabel: 'use_lag_pips',
      icon: Icons.timeline,
      read: (s) => s.useLagPips,
      enableAction: 'v_weapon_pip_set_lag',
      disableAction: 'v_weapon_pip_set_lead',
    ),
    'weapon-single-pips': (
      label: 'SINGLE PIP',
      paletteLabel: 'use_single_pips',
      icon: Icons.filter_tilt_shift,
      read: (s) => s.useSinglePips,
      enableAction: 'v_weapon_pip_combination_type_set_single',
      disableAction: 'v_weapon_pip_combination_type_set_combined_weapon_group',
    ),
    'weapon-fading-pips': (
      label: 'FADE PIPS',
      paletteLabel: 'use_fading_pips',
      icon: Icons.gradient,
      read: (s) => s.useFadingPips,
      enableAction: 'v_weapon_pip_fade_on',
      disableAction: 'v_weapon_pip_fade_off',
    ),
  },
);
