{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit MaterialReg;

{ The design-time part of the Material controls: the palette page Material Controls,
  the controls first, then the components that show themselves at run time. }

interface

procedure Register;

implementation

uses Classes, MaterialCtrls;

procedure Register;
begin
  RegisterComponents('Material Controls', [TSwitch, TSlider, TTextField, TSearchBar, TCard, TChip, TChipGroup,
    TSegmentedButton, TFloatingActionButton, TCircularProgress, TMaterialList, TBadge, TBottomNavigation, TTabBar,
    TBottomSheet, TAppBar, TSnackbar, TNavigationDrawer, TMaterialDatePicker, TMaterialTimePicker]);
end;

end.