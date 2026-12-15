{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit MaterialRoles;

{ Material 3's colour roles the controls are drawn in, with Material 3's baseline colours ($RRGGBB) and the names of the
  device's palette colours (Android 12 and later, from its wallpaper; the error and the high container's Android 14's, else the
  baseline), light and dark. The Android runtime's Controls
  reads them on the device (ThemeColor); MaterialCtrls compiled for Windows draws the Form Designer's picture in the
  light baseline. A unit of its own, depending on nothing, so that both compile it. }

interface

type
  TThemeRole = (trPrimary, trOnPrimary, trOutline, trOutlineVariant, trOnSurface, trOnSurfaceVariant,
    trSecondaryContainer, trOnSecondaryContainer, trPrimaryContainer, trOnPrimaryContainer, trSurface,
    trSurfaceContainerLow, trSurfaceContainer, trSurfaceContainerHighest, trInverseSurface, trInverseOnSurface,
    trInversePrimary, trError, trOnError, trSurfaceContainerHigh);

const
  BaselineColors: array[Boolean, TThemeRole] of Integer = (
    ($6750A4, $FFFFFF, $79747E, $CAC4D0, $1D1B20, $49454F, $E8DEF8, $1D192B, $EADDFF, $21005D, $FEF7FF, $F7F2FA,
     $F3EDF7, $E6E0E9, $322F35, $F5EFF7, $D0BCFF, $B3261E, $FFFFFF, $ECE6F0),
    ($D0BCFF, $381E72, $938F99, $49454F, $E6E0E9, $CAC4D0, $4A4458, $E8DEF8, $4F378B, $EADDFF, $141218, $1D1B20,
     $211F26, $36343B, $E6E0E9, $322F35, $6750A4, $F2B8B5, $601410, $2B2930));
  SystemColors: array[Boolean, TThemeRole] of string = (
    ('system_accent1_600', 'system_accent1_0', 'system_neutral2_500', 'system_neutral2_200', 'system_neutral1_900',
     'system_neutral2_700', 'system_accent2_100', 'system_accent2_900', 'system_accent1_100', 'system_accent1_900',
     'system_neutral1_10', 'system_neutral1_50', 'system_neutral1_50', 'system_neutral1_100', 'system_neutral1_800',
     'system_neutral1_50', 'system_accent1_200', 'system_error_light', 'system_on_error_light',
     'system_surface_container_high_light'),
    ('system_accent1_200', 'system_accent1_800', 'system_neutral2_400', 'system_neutral2_700', 'system_neutral1_100',
     'system_neutral2_200', 'system_accent2_700', 'system_accent2_100', 'system_accent1_700', 'system_accent1_100',
     'system_neutral1_900', 'system_neutral1_900', 'system_neutral1_900', 'system_neutral1_800', 'system_neutral1_100',
     'system_neutral1_800', 'system_accent1_600', 'system_error_dark', 'system_on_error_dark',
     'system_surface_container_high_dark'));

implementation

end.
