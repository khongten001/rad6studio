{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{                                                          }
{**********************************************************}

program D6Studio;

{ D6 Studio - an IDE for Delphi 6 projects.
  D6Studio.exe [project.dpr | file.pas ...]

  The project opens in Delphi 6 as it is: D6Studio.dof holds the options (run-time packages,
  search path, output folders ..\bin and ..\dcu) and every unit is listed below with its file,
  so the Project Manager shows them; a new unit goes into the uses clause here as well.

  ShareMem comes first, before any unit allocates memory: the whole IDE - the run-time packages
  and every design package with it - allocates from borlndmm.dll, as Delphi 6's IDE does, so that
  an expert DLL of Delphi 1-3 built with ShareMem shares its strings with it (SdOtaLegacy).
  borlndmm.dll is Delphi 6's, found through the PATH as its run-time packages.

  The resources are two files. D6Studio.res is the project's own: the program icon MAINICON and
  the version information, which Project | Options of the IDE (Delphi 6, D6 Studio) writes - the
  Version Info page, and its build number at each compile (Auto-increment build number). It is
  linked by its name, not as *.res: D6 Studio puts a manifest of its own into a project's *.res,
  and the program's manifest is D6StudioRes.res's. D6StudioRes.res is made from D6StudioRes.rc
  (the manifest, a new project's icon, the icon set, the start-up screen's picture): the $R names
  both, so the IDE compiles the script with brcc32; dcc32 reads only the .res, so a
  command-line build runs brcc32 itself. }

{$IFDEF RAD6}
{RAD6Studio.res: D6Studio.res with RAD_Logo.ico, made by Build-IdeBCB6.ps1}
{$R RAD6Studio.res}
{$ELSE}
{$R D6Studio.res}
{$ENDIF}
{$R 'D6StudioRes.res' 'D6StudioRes.rc'}

uses
  ShareMem,
  Windows,
  SysUtils,
  Classes,
  Forms,
  SdCompat in 'ide\SdCompat.pas',
  SdOtaD7 in 'ide\SdOtaD7.pas',
  SdTarget in 'ide\SdTarget.pas',
  SdMain in 'ide\SdMain.pas' {AppBuilder},
  SdCheckImages in 'ide\SdCheckImages.pas',
  SdUI in 'ide\SdUI.pas',
  SdHints in 'ide\SdHints.pas',
  SdIcons in 'ide\SdIcons.pas',
  SdDelphiDir in 'ide\SdDelphiDir.pas',
  SdSettings in 'ide\SdSettings.pas',
  SdEnvOptions in 'ide\SdEnvOptions.pas',
  SdVarLists in 'ide\SdVarLists.pas',
  SdExpertList in 'ide\SdExpertList.pas',
  SdDiag in 'runtime\SdDiag.pas',
  SdCrashLog in 'ide\SdCrashLog.pas',
  SdCrashReports in 'ide\SdCrashReports.pas',
  SdDesignHost in 'designer\SdDesignHost.pas',
  SdFormDesigner in 'designer\SdFormDesigner.pas',
  SdDfmConvert in 'designer\SdDfmConvert.pas',
  SdFormPositioner in 'designer\SdFormPositioner.pas',
  SdDesignMenus in 'designer\SdDesignMenus.pas',
  SdCIEngine in 'codeinsight\SdCIEngine.pas',
  SdExplorerEdit in 'codeinsight\SdExplorerEdit.pas',
  SdRefactor in 'codeinsight\SdRefactor.pas',
  SdQuickFix in 'codeinsight\SdQuickFix.pas',
  SdDocComment in 'codeinsight\SdDocComment.pas',
  SdUnused in 'codeinsight\SdUnused.pas',
  SdCodeLens in 'codeinsight\SdCodeLens.pas',
  SdUnitIndex in 'codeinsight\SdUnitIndex.pas',
  SdCallHierarchy in 'codeinsight\SdCallHierarchy.pas',
  SdTypeHierarchy in 'codeinsight\SdTypeHierarchy.pas',
  SdParamNames in 'codeinsight\SdParamNames.pas',
  SdLineValues in 'codeinsight\SdLineValues.pas',
  SdInspect in 'codeinsight\SdInspect.pas',
  SdRefactorGen in 'codeinsight\SdRefactorGen.pas',
  SdUnitGraph in 'codeinsight\SdUnitGraph.pas',
  SdRefactorClean in 'codeinsight\SdRefactorClean.pas',
  SdRefactorMove in 'codeinsight\SdRefactorMove.pas',
  SdMetrics in 'codeinsight\SdMetrics.pas',
  SdCodeInsight in 'codeinsight\SdCodeInsight.pas',
{$IFDEF RAD6}
  { the C++ index: M1 - its own lexer, declaration parser and model, and the provider }
  SdCppPrep in 'codeinsight\SdCppPrep.pas',
  SdCppLex in 'codeinsight\SdCppLex.pas',
  SdCppDecl in 'codeinsight\SdCppDecl.pas',
  SdCppModel in 'codeinsight\SdCppModel.pas',
  SdCppIndex in 'codeinsight\SdCppIndex.pas',
  SdCppDiag in 'codeinsight\SdCppDiag.pas',
  SdCppNav in 'codeinsight\SdCppNav.pas',
  SdCppInsight in 'codeinsight\SdCppInsight.pas',
{$ENDIF}
  SdFormSrc in 'codeinsight\SdFormSrc.pas',
  SdDfmText in 'codeinsight\SdDfmText.pas',
  SdNamedLib in 'codeinsight\SdNamedLib.pas',
  SdFormQuery in 'codeinsight\SdFormQuery.pas',
  SdStructSearch in 'codeinsight\SdStructSearch.pas',
  SdPasLex in 'codeinsight\SdPasLex.pas',
  SdPasBlocks in 'codeinsight\SdPasBlocks.pas',
  SdPasParser in 'codeinsight\SdPasParser.pas',
  SdPasCheck in 'codeinsight\SdPasCheck.pas',
  SdFormatter in 'codeinsight\SdFormatter.pas',
  SdDroidRules in 'codeinsight\SdDroidRules.pas',
  SdDbgDisasm in 'debugger\SdDbgDisasm.pas',
  SdDbgLeaks in 'debugger\SdDbgLeaks.pas',
  SdDbgHeap in 'debugger\SdDbgHeap.pas',
  SdDbgTarget in 'debugger\SdDbgTarget.pas',
  SdRdProto in 'debugger\SdRdProto.pas',
  SdDbgRemote in 'debugger\SdDbgRemote.pas',
  SdRemoteDeploy in 'ide\SdRemoteDeploy.pas',
  SdDbgEngine in 'debugger\SdDbgEngine.pas',
  SdDbgPatch in 'debugger\SdDbgPatch.pas',
  SdDbgEval in 'debugger\SdDbgEval.pas',
  SdDbgModules in 'debugger\SdDbgModules.pas',
  SdProfile in 'debugger\SdProfile.pas',
  SdSampleLoop in 'debugger\SdSampleLoop.pas',
  SdProfSampler in 'debugger\SdProfSampler.pas',
  SdProcStats in 'debugger\SdProcStats.pas',
  SdCoverage in 'debugger\SdCoverage.pas',
  SdDbgTD32 in 'debugger\SdDbgTD32.pas',
  SdDesignEnv in 'designer\SdDesignEnv.pas',
  SdObjInsp in 'designer\SdObjInsp.pas' {ObjectInspector},
  SdOsFrame in 'designer\SdOsFrame.pas',
  SdCompletion in 'editor\SdCompletion.pas',
  SdSciDefs in 'editor\SdSciDefs.pas',
  SdSciEdit in 'editor\SdSciEdit.pas',
  SdSciScroll in 'editor\SdSciScroll.pas',
  SdSciMinimap in 'editor\SdSciMinimap.pas',
  SdSciSticky in 'editor\SdSciSticky.pas',
  SdSciPeek in 'editor\SdSciPeek.pas',
  SdEncoding in 'editor\SdEncoding.pas',
  SdSpell in 'editor\SdSpell.pas',
  SdSciLexDefs in 'editor\SdSciLexDefs.pas',
  SdCompBar in 'ide\SdCompBar.pas' {ComponentBar},
  SdTabStrip in 'ide\SdTabStrip.pas',
  SdNavHistory in 'ide\SdNavHistory.pas',
  SdEditorThemes in 'editor\SdEditorThemes.pas',
  SdEditorOptions in 'editor\SdEditorOptions.pas',
  SdKeymaps in 'editor\SdKeymaps.pas',
  SdDebuggerOptions in 'ide\SdDebuggerOptions.pas',
  SdFormatterOptions in 'ide\SdFormatterOptions.pas',
  SdCodeTemplates in 'ide\SdCodeTemplates.pas',
  SdEditorOptionsFrame in 'ide\SdEditorOptionsFrame.pas' {EditorOptionsFrame: TFrame},
  SdDebuggerOptionsFrame in 'ide\SdDebuggerOptionsFrame.pas' {DebuggerOptionsFrame: TFrame},
  SdFormatterFrame in 'ide\SdFormatterFrame.pas' {FormatterFrame: TFrame},
  SdFormatterPreview in 'ide\SdFormatterPreview.pas' {FormatterPreview},
  SdOptionsDlg in 'ide\SdOptionsDlg.pas' {OptionsDlg},
  SdCodeTemplatesDlg in 'ide\SdCodeTemplatesDlg.pas' {CodeTemplatesDlg},
  SdAddCodeTemplateDlg in 'ide\SdAddCodeTemplateDlg.pas' {AddCodeTemplateDlg},
  SdExceptRangeDlg in 'ide\SdExceptRangeDlg.pas' {ExceptRangeDlg},
  SdCustomizeDlg in 'ide\SdCustomizeDlg.pas' {CustomizeDlg},
  SdAddTodoDlg in 'ide\SdAddTodoDlg.pas' {AddTodoDlg},
  SdTodo in 'ide\SdTodo.pas',
  SdTodoFilterDlg in 'ide\SdTodoFilterDlg.pas' {TodoFilterDlg},
  SdTableOptionsDlg in 'ide\SdTableOptionsDlg.pas' {TableOptionsDlg},
  SdAddModuleDlg in 'ide\SdAddModuleDlg.pas' {AddModuleDlg},
  SdAttachDlg in 'ide\SdAttachDlg.pas' {AttachDlg},
  SdProjectGroup in 'ide\SdProjectGroup.pas',
  SdMsgInfo in 'ide\SdMsgInfo.pas',
  SdBaseFrame in 'ide\SdBaseFrame.pas' {SdFrame: TFrame},
  SdSplitViewFrame in 'ide\SdSplitViewFrame.pas' {SdSplitView: TFrame},
  SdDiagram in 'ide\SdDiagram.pas',
  SdRichDoc in 'ide\SdRichDoc.pas',
  SdMarkdown in 'ide\SdMarkdown.pas',
  SdRichView in 'ide\SdRichView.pas',
  SdTextDiff in 'ide\SdTextDiff.pas',
  SdHistory in 'ide\SdHistory.pas',
  SdHash in 'codeinsight\SdHash.pas',
  SdDiffPane in 'ide\SdDiffPane.pas',
  SdHistoryFrame in 'ide\SdHistoryFrame.pas' {SdHistoryView: TFrame},
  SdBrowserFrame in 'ide\SdBrowserFrame.pas' {SdBrowser: TFrame},
  SdCallHierarchyFrame in 'ide\SdCallHierarchyFrame.pas' {SdCallHierarchy: TFrame},
  SdTypeHierarchyFrame in 'ide\SdTypeHierarchyFrame.pas' {SdTypeHierarchy: TFrame},
  SdTypeLib in 'ide\SdTypeLib.pas',
  SdImportTypeLibDlg in 'ide\SdImportTypeLibDlg.pas' {ImportTypeLibDlg},
  SdTypeLibViewFrame in 'ide\SdTypeLibViewFrame.pas' {SdTypeLibView: TFrame},
  SdRepository in 'ide\SdRepository.pas',
  SdAddRepositoryDlg in 'ide\SdAddRepositoryDlg.pas' {AddRepositoryDlg},
  SdRepositoryDlg in 'ide\SdRepositoryDlg.pas' {RepositoryDlg},
  SdCompTemplateDlg in 'ide\SdCompTemplateDlg.pas' {CompTemplateDlg},
  SdImportCore in 'import\SdImportCore.pas',
  SdImportOptions in 'import\SdImportOptions.pas',
  SdImportFiles in 'import\SdImportFiles.pas',
  SdImportDlg in 'import\SdImportDlg.pas' {ImportDelphiDlg},
  SdDockFloat in 'ide\SdDockFloat.pas' {DockFloatForm},
  SdDock in 'ide\SdDock.pas',
  SdFileNames in 'ide\SdFileNames.pas',
  SdDebugUI in 'ide\SdDebugUI.pas',
  SdColumnTreeFrame in 'ide\SdColumnTreeFrame.pas' {SdColumnTree: TFrame},
  SdDebugViews in 'ide\SdDebugViews.pas',
  SdCpuView in 'ide\SdCpuView.pas' {CpuView},
  SdDebugInspector in 'ide\SdDebugInspector.pas' {InspectorView},
  SdWatchViewFrame in 'ide\SdWatchViewFrame.pas' {SdWatchView: TFrame},
  SdDesignWin in 'ide\SdDesignWin.pas',
  SdDialogs in 'ide\SdDialogs.pas',
  SdAboutDlg in 'ide\SdAboutDlg.pas' {AboutDlg},
  SdPersonalNoteDlg in 'ide\SdPersonalNoteDlg.pas' {PersonalNoteDlg},
  SdSplash in 'ide\SdSplash.pas' {SplashForm},
  SdCompileDlg in 'ide\SdCompileDlg.pas' {CompileDlg},
  SdEnvOptionsFrame in 'ide\SdEnvOptionsFrame.pas' {EnvOptionsFrame: TFrame},
  SdEvalDlg in 'ide\SdEvalDlg.pas' {EvalDlg},
  SdFindDlg in 'ide\SdFindDlg.pas' {FindDlg},
  SdFindInFilesDlg in 'ide\SdFindInFilesDlg.pas' {FindInFilesDlg},
  SdFindInFormsDlg in 'ide\SdFindInFormsDlg.pas' {FindInFormsDlg},
  SdStructSearchDlg in 'ide\SdStructSearchDlg.pas' {StructSearchDlg},
  SdInputDlg in 'ide\SdInputDlg.pas' {InputDlg},
  SdRefactorDlg in 'ide\SdRefactorDlg.pas' {RefactorDlg},
  SdRefactorListDlg in 'ide\SdRefactorListDlg.pas' {RefactorListDlg},
  SdChangeParamsDlg in 'ide\SdChangeParamsDlg.pas' {ChangeParamsDlg},
  SdListDlg in 'ide\SdListDlg.pas' {ListDlg},
  SdInsight in 'ide\SdInsight.pas' {InsightForm},
  SdInstallCompDlg in 'ide\SdInstallCompDlg.pas' {InstallCompDlg},
  SdAlignDlg in 'ide\SdAlignDlg.pas' {AlignDlg},
  SdSizeDlg in 'ide\SdSizeDlg.pas' {SizeDlg},
  SdScaleDlg in 'ide\SdScaleDlg.pas' {ScaleDlg},
  SdMacroPlayDlg in 'ide\SdMacroPlayDlg.pas' {MacroPlayDlg},
  SdTabOrderDlg in 'ide\SdTabOrderDlg.pas' {TabOrderDlg},
  SdWindowListDlg in 'ide\SdWindowListDlg.pas' {WindowListDlg},
  SdDesktopDlg in 'ide\SdDesktopDlg.pas' {DesktopDlg},
  SdDesktopDeleteDlg in 'ide\SdDesktopDeleteDlg.pas' {DesktopDeleteDlg},
  SdNamedListDlg in 'ide\SdNamedListDlg.pas' {NamedListDlg},
  SdDesktopsDlg in 'ide\SdDesktopsDlg.pas' {DesktopsDlg},
  SdBuildConfigsDlg in 'ide\SdBuildConfigsDlg.pas' {BuildConfigsDlg},
  SdCaptionBar in 'ide\SdCaptionBar.pas',
  SdDWrite in 'ide\SdDWrite.pas',
  SdGdip in 'ide\SdGdip.pas',
  SdTransferDlg in 'ide\SdTransferDlg.pas' {TransferDlg},
  SdTransEditDlg in 'ide\SdTransEditDlg.pas' {TransEditDlg},
  SdFindErrorDlg in 'ide\SdFindErrorDlg.pas' {FindErrorDlg},
  SdBrowseSymbolDlg in 'ide\SdBrowseSymbolDlg.pas' {BrowseSymbolDlg},
  SdCompInfoDlg in 'ide\SdCompInfoDlg.pas' {CompInfoDlg},
  SdNewCompDlg in 'ide\SdNewCompDlg.pas' {NewCompDlg},
  SdPackageAddDlg in 'ide\SdPackageAddDlg.pas' {PackageAddDlg},
  SdPackageViewFrame in 'ide\SdPackageViewFrame.pas' {SdPackageView: TFrame},
  SdResImage in 'ide\SdResImage.pas',
  SdResources in 'ide\SdResources.pas',
  SdResourceViewFrame in 'ide\SdResourceViewFrame.pas' {SdResourceView: TFrame},
  SdResPage in 'ide\SdResPage.pas',
  SdImageEditFrame in 'ide\SdImageEditFrame.pas' {ImageEditFrame: TFrame},
  SdNewImageDlg in 'ide\SdNewImageDlg.pas' {NewImageDlg},
  SdStringTableFrame in 'ide\SdStringTableFrame.pas' {StringTableFrame: TFrame},
  SdResTextFrame in 'ide\SdResTextFrame.pas' {ResTextFrame: TFrame},
  SdResPropsDlg in 'ide\SdResPropsDlg.pas' {ResPropsDlg},
  SdImageSizeDlg in 'ide\SdImageSizeDlg.pas' {ImageSizeDlg},
  SdImageTextDlg in 'ide\SdImageTextDlg.pas' {ImageTextDlg},
  SdColorEditDlg in 'ide\SdColorEditDlg.pas' {ColorEditDlg},
  SdHexEditFrame in 'ide\SdHexEditFrame.pas' {HexEditFrame: TFrame},
  SdSourceBPDlg in 'ide\SdSourceBPDlg.pas' {SourceBPDlg},
  SdWatchEditDlg in 'ide\SdWatchEditDlg.pas' {WatchEditDlg},
  SdNewItemsDlg in 'ide\SdNewItemsDlg.pas' {NewItemsDlg},
  SdNewThreadDlg in 'ide\SdNewThreadDlg.pas' {NewThreadDlg},
  SdPrintDlg in 'ide\SdPrintDlg.pas' {PrintDlg},
  SdVarEntryDlg in 'ide\SdVarEntryDlg.pas' {VarEntryDlg},
  SdListEditDlg in 'ide\SdListEditDlg.pas' {ListEditDlg},
  SdRunParamsDlg in 'ide\SdRunParamsDlg.pas' {RunParamsDlg},
  SdProjOptionsFrame in 'ide\SdProjOptionsFrame.pas' {ProjOptionsFrame: TFrame},
  SdReplaceDlg in 'ide\SdReplaceDlg.pas' {ReplaceDlg},
  SdDesignUndo in 'ide\SdDesignUndo.pas',
  SdUndo in 'ide\SdUndo.pas',
  SdPageFileSystem in 'ide\SdPageFileSystem.pas',
  SdEditorPage in 'ide\SdEditorPage.pas' {EditorPage: TFrame},
  SdInlineCompletion in 'ide\SdInlineCompletion.pas',
  SdPEHeader in 'ide\SdPEHeader.pas',
  SdProject in 'ide\SdProject.pas',
  SdBuildConfigs in 'ide\SdBuildConfigs.pas',
  SdBuildRun in 'ide\SdBuildRun.pas',
  SdApk in 'android\SdApk.pas',
  SdDex in 'android\SdDex.pas',
  SdDroidSyms in 'android\SdDroidSyms.pas',
  SdDroidForms in 'android\SdDroidForms.pas',
  SdDroidComp in 'android\SdDroidComp.pas',
  SdDroidBuild in 'android\SdDroidBuild.pas',
  SdDroidDevices in 'android\SdDroidDevices.pas',
  SdAab in 'android\SdAab.pas',
  SdAar in 'android\SdAar.pas',
  SdDbgJdwp in 'debugger\SdDbgJdwp.pas',
  SdDroidDebug in 'android\SdDroidDebug.pas',
  SdDroidCppExpr in 'android\SdDroidCppExpr.pas',
  SdDroidCppRules in 'android\SdDroidCppRules.pas',
  SdDroidIr in 'android\SdDroidIr.pas',
  SdCppLex2 in 'android\SdCppLex2.pas',
  SdCppPrep2 in 'android\SdCppPrep2.pas',
  SdCppParse in 'android\SdCppParse.pas',
  SdCppSem in 'android\SdCppSem.pas',
  SdDroidCpp in 'android\SdDroidCpp.pas',
  SdHppGen in 'android\SdHppGen.pas',
  SdCodeExplorer in 'ide\SdCodeExplorer.pas' {CodeExplorerView},
  SdObjTreeView in 'ide\SdObjTreeView.pas' {ObjTreeView},
  SdNavBar in 'ide\SdNavBar.pas' {NavigationBar},
  SdPageBar in 'ide\SdPageBar.pas',
  SdPanels in 'ide\SdPanels.pas',
  SdZoom in 'ide\SdZoom.pas',
  SdProjectManager in 'ide\SdProjectManager.pas' {ProjectManagerView},
  SdTodoView in 'ide\SdTodoView.pas' {TodoListView},
  SdSearchResults in 'ide\SdSearchResults.pas' {SearchResultsView},
  SdRefactorView in 'ide\SdRefactorView.pas' {RefactoringsView},
  SdBaseView in 'ide\SdBaseView.pas' {SdView},
  SdBreakpointsView in 'ide\SdBreakpointsView.pas' {BreakpointsView},
  SdMacros in 'ide\SdMacros.pas',
  SdMacrosView in 'ide\SdMacrosView.pas' {MacrosView},
  SdBookmarksView in 'ide\SdBookmarksView.pas' {BookmarksView},
  SdLogcatView in 'ide\SdLogcatView.pas' {LogcatView},
  SdFileExplorer in 'ide\SdFileExplorer.pas' {FileExplorerView},
  SdDataDrivers in 'ide\SdDataDrivers.pas',
  SdDataDrop in 'ide\SdDataDrop.pas',
  SdDataExplorer in 'ide\SdDataExplorer.pas' {DataExplorerView},
  SdConnectionDlg in 'ide\SdConnectionDlg.pas' {ConnectionDlg},
  SdSqlScript in 'ide\SdSqlScript.pas',
  SdQueryResults in 'ide\SdQueryResults.pas' {QueryResultsView},
  SdMetricsView in 'ide\SdMetricsView.pas' {MetricsView},
  SdTreeList in 'ide\SdTreeList.pas',
  SdFlameGraph in 'ide\SdFlameGraph.pas',
  SdProfilerView in 'ide\SdProfilerView.pas' {ProfilerView},
  SdTests in 'ide\SdTests.pas',
  SdTestView in 'ide\SdTestView.pas' {TestExplorerView},
  SdTestExplorer in 'ide\SdTestExplorer.pas',
  SdDataTools in 'ide\SdDataTools.pas',
  SdUpdater in 'ide\SdUpdater.pas',
  SdDesktops in 'ide\SdDesktops.pas',
  SdResTools in 'ide\SdResTools.pas',
  SdPackageTools in 'ide\SdPackageTools.pas',
  SdRefactorTools in 'ide\SdRefactorTools.pas',
  SdFormTools in 'ide\SdFormTools.pas',
  SdStructTools in 'ide\SdStructTools.pas',
  SdRunTools in 'ide\SdRunTools.pas',
  SdEncTools in 'ide\SdEncTools.pas',
  SdFormReload in 'ide\SdFormReload.pas',
  SdNewTestDlg in 'ide\SdNewTestDlg.pas' {NewTestDlg},
  SdLeaksView in 'ide\SdLeaksView.pas' {LeaksView},
  SdCrashView in 'ide\SdCrashView.pas' {CrashReportsView},
  SdHeapView in 'ide\SdHeapView.pas' {HeapView},
  SdDiagGraph in 'ide\SdDiagGraph.pas',
  SdDiagView in 'ide\SdDiagView.pas' {DiagToolsView},
  SdMessageView in 'ide\SdMessageView.pas',
  SdOtaCore in 'ide\SdOtaCore.pas',
  SdOtaEditWindow in 'ide\SdOtaEditWindow.pas' {EditWindow},
  SdOtaModules in 'ide\SdOtaModules.pas',
  SdOtaEditors in 'ide\SdOtaEditors.pas',
  SdOtaFormEditor in 'ide\SdOtaFormEditor.pas',
  SdOtaResources in 'ide\SdOtaResources.pas',
  SdOtaDebug in 'ide\SdOtaDebug.pas',
  SdOtaDesktop in 'ide\SdOtaDesktop.pas',
  SdOtaPalette in 'ide\SdOtaPalette.pas',
  SdPaletteEngine in 'ide\SdPaletteEngine.pas',
  SdPaletteBar in 'ide\SdPaletteBar.pas',
  SdOtaViews in 'ide\SdOtaViews.pas',
  SdOtaToDo in 'ide\SdOtaToDo.pas',
  SdOtaCodeInsight in 'ide\SdOtaCodeInsight.pas',
  SdOtaSpeedSettings in 'ide\SdOtaSpeedSettings.pas',
  SdOtaToolsFilter in 'ide\SdOtaToolsFilter.pas',
  SdOtaRecord in 'ide\SdOtaRecord.pas',
  SdOtaFileSystems in 'ide\SdOtaFileSystems.pas',
  SdOtaLegacyModules in 'ide\SdOtaLegacyModules.pas',
  SdOtaLegacy in 'ide\SdOtaLegacy.pas',
  SdOtaServices in 'ide\SdOtaServices.pas',
  SdOtaStudio in 'ide\SdOtaStudio.pas',
  SdHttp in 'ide\SdHttp.pas',
  SdUpdate in 'ide\SdUpdate.pas',
  SdSysInfo in 'ide\SdSysInfo.pas',
  SdHelp in 'ide\SdHelp.pas',
  SdUpdateDlg in 'ide\SdUpdateDlg.pas' {UpdateDlg};

{ The end of the process, without finalization (the design packages are never unloaded) and
  without the unload code of the DLLs that are still loaded. Windows unloads them in the reverse
  order of their initialization, which puts borlndmm.dll before rtl70.bpl here; Borland's
  borlndmm.dll frees all its memory as it is unloaded (the modernizer's keeps it:
  System.KeepMemoryAtUnload), and rtl70.bpl's unload code then reads blocks of it - its list of
  module unload procedures -: an access violation at every exit. }
procedure EndProcess(Code: Cardinal);
begin
  TerminateProcess(GetCurrentProcess, Code);
end;

var
  { the environment block and the current folder D6 Studio was started with, for StartAgain: the
    session changes both (PATH gets Delphi's Bin and Projects\Bpl, the user's overrides of
    Environment Options are applied, the folder is the project's), and a new start must not take
    those for its originals }
  StartEnvironment: WideString;
  StartFolder: WideString;

procedure KeepStartState;
var
  Block, P: PWideChar;
  Len: Integer;
  Dir: array[0..MAX_PATH] of WideChar;
begin
  Block := GetEnvironmentStringsW;
  if Block <> nil then
  try
    { the strings one after the other, each with its #0, the block ending with one more }
    P := Block;
    Len := 0;
    while P^ <> #0 do
    begin
      Inc(Len, lstrlenW(P) + 1);
      Inc(P, lstrlenW(P) + 1);
    end;
    SetString(StartEnvironment, Block, Len + 1);
  finally
    FreeEnvironmentStringsW(Block);
  end;
  if GetCurrentDirectoryW(MAX_PATH, Dir) > 0 then StartFolder := Dir;
end;

{ D6 Studio started again (TAppBuilder.RestartWanted: a new UI font): its EXE without arguments, in
  the environment and folder it was started with (KeepStartState), so it opens the last project as
  every start does. The settings are saved and the experts shut down; this process ends right
  after, also when the new one could not be started (said in a message box) }
procedure StartAgain;
var
  Exe: array[0..MAX_PATH] of WideChar;
  Cmd: WideString;
  Env, Dir: PWideChar;
  SI: TStartupInfo;
  PI: TProcessInformation;
begin
  if GetModuleFileNameW(0, Exe, MAX_PATH) = 0 then Exit;
  Cmd := '"' + WideString(Exe) + '"';
  Env := nil;
  if StartEnvironment <> '' then Env := PWideChar(StartEnvironment);
  Dir := nil;
  if StartFolder <> '' then Dir := PWideChar(StartFolder);
  FillChar(SI, SizeOf(SI), 0);
  SI.cb := SizeOf(SI);
  if CreateProcessW(nil, PWideChar(Cmd), nil, nil, False, CREATE_UNICODE_ENVIRONMENT, Env, Dir, SI, PI) then
  begin
    CloseHandle(PI.hThread);
    CloseHandle(PI.hProcess);
  end
  else
    MessageBox(0, PChar('D6 Studio could not start again.'#13#10#13#10 + SysErrorMessage(GetLastError)),
      'D6 Studio', MB_OK or MB_ICONERROR);
end;

procedure StartupError(E: Exception);
begin
  TSplashForm.Finish;
  LogException(E, 'startup', ErrorLogFile);
  MessageBox(0, PChar('D6 Studio could not start.'#13#10#13#10 + E.ClassName + ': ' + E.Message),
    'D6 Studio', MB_OK or MB_ICONERROR);
end;

{ a file of the command line or the last project, opened once the main window is there: what
  goes wrong is logged and reported, and D6 Studio runs on - a last project that cannot be
  opened is not opened at the next start either }
procedure OpenAtStart(const FileName: string; IsLast: Boolean);
begin
  try
    MainForm.OpenAny(FileName);
  except
    on E: Exception do
    begin
      if IsLast then
        Settings.DeleteKey('Project', 'Last');
      if not(E is EAbort) then
      begin
        LogException(E, 'startup', ErrorLogFile);
        MessageBox(MainForm.Handle, PChar('D6 Studio could not open ' + FileName + #13#10#13#10 +
          E.ClassName + ': ' + E.Message), 'D6 Studio', MB_OK or MB_ICONERROR);
      end;
    end;
  end;
end;

var
  I: Integer;
  Last, Reason: string;
  Files: TStringList;
begin
  KeepStartState;
  InstallCrashLog(ErrorLogFile);
  { before any design package or expert loads: older ones run code they made in data memory }
  DepOffForProcess;
  try
    { D6 Studio is drawn with the visual styles of Windows: without them it does not start
      (the cloaked test instance leaves without a message) }
    if not UIThemesAvailable(Reason) then
    begin
      if GetEnvironmentVariable('D6S_POS') = '' then
        MessageBox(0, PChar('D6 Studio cannot run on this system.'#13#10#13#10 + Reason), 'D6 Studio',
          MB_OK or MB_ICONERROR);
      EndProcess(2);
    end;
    LoadSettings;
    { the experts' settings are Delphi 6's key's: what D6 Studio kept of them before goes there once }
    ShareExpertSettings;
    UIFontOverride := Settings.ReadString('UI', 'FontName', '');
    UIFontSizeOverride := Settings.ReadInteger('UI', 'FontSize', 0);
    InitAppearance;
    { every hint in D6 Studio's look, the VCL's too }
    InstallHintWindow;
    Application.Initialize;
{$IFDEF RAD6}
    Application.Title := 'RAD Studio';
{$ELSE}
    Application.Title := 'D6 Studio';
{$ENDIF}
    { the start-up screen, as Delphi 6's, while the packages load and the main window is made }
    TSplashForm.Start;
    DesignHost.LoadInstalledPackages;
    TSplashForm.Status('Creating the main window...');
    Application.CreateForm(TAppBuilder, MainForm);
    { Delphi's edit window as experts find it past the Open Tools API, before the first expert is
      loaded (SdOtaEditWindow): the editor's menus move to it }
    CreateEditWindow(MainForm, MainForm.EditorLocalMenu, MainForm.BackMenu, MainForm.ForwardMenu,
      MainForm.TabPopup, DelphiBin);
    { the experts' DLLs once the main window is Application.MainForm, then the IDE experts among
      the packages: they put their menus into the main window as they register (the Open Tools
      API) }
    TSplashForm.Status('Loading experts...');
    { what experts put on the start-up screen, laid out after each (SdSplash) }
    OtaExpertLoaded := SplashExpertsAdded;
    OtaLoadExperts;
    DesignHost.LoadDeferredPackages;
    SplashExpertsAdded;
    OtaExpertLoaded := nil;
    { the experts' windows they made meanwhile: their views placed as the arrangement has them }
    MainForm.ExpertsLoaded;
    { designide's desktop forms hear that the main window was made once the experts are there,
      as in Delphi's start (SdOtaDesktop) }
    DeskMainFormCreated(MainForm);
    { the window first: opening a project may ask questions; it appears laid out and painted,
      in the state it was closed in (maximized: TAppBuilder.ApplyStartState) }
    MainForm.ApplyStartState;
    UIShowPainted(MainForm);
    TSplashForm.Finish;
    UITestStartShot(MainForm);
    UITestYieldForeground;
    MainForm.ShowFloatingViews; // the floating views' windows after the main window
    DeskMainFormShown(MainForm);
    { the files of the command line, as usable names (SdFileNames: also names outside the code page) }
    Files := TStringList.Create;
    try
      CommandLineFiles(Files);
      for I := Files.Count - 1 downto 0 do
        if IsNoSplashSwitch(Files[I]) then
          Files.Delete(I);
      if Files.Count > 0 then
      begin
        for I := 0 to Files.Count - 1 do
          if FileExistsU(Files[I]) then
            OpenAtStart(ExpandPathU(Files[I]), False);
      end
      else
      begin
        Last := Settings.ReadString('Project', 'Last', '');
        if (Last <> '') and FileExists(Last) and Settings.ReadBool('UI', 'ReopenLast', True) then
          OpenAtStart(Last, True);
      end;
    finally
      Files.Free;
    end;
    { a new installation: the settings of Delphi 6 that D6 Studio keeps apart offered once }
    MainForm.OfferImportAtFirstStart;
    { a newer version's first start: what changed, in a tab }
    MainForm.ShowReleaseNotesAfterUpdate;
    { a newer release looked for in the background, when it is due }
    MainForm.CheckForUpdates(False);
  except
    on E: Exception do
    begin
      StartupError(E);
      EndProcess(1);
    end;
  end;
  Application.Run;
  { the experts' wizards are told Destroyed and released, the DLL experts terminated, the experts'
    packages unloaded: the main form, whose destructor would do it, is never freed }
  try
    OtaShutdown;
  except
    on E: Exception do
      OtaError(E, 'shutdown');
  end;
  if MainForm.UpdateSetup <> '' then
  begin
    if not RunUpdateSetup(MainForm.UpdateSetup) then
      MessageBox(0, PChar('The setup of the update could not be started:'#13#10 + MainForm.UpdateSetup +
        #13#10#13#10 + SysErrorMessage(GetLastError)), 'D6 Studio', MB_OK or MB_ICONERROR);
  end
  else if MainForm.RestartWanted then StartAgain;
  EndProcess(0);
end.
