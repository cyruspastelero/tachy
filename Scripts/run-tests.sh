#!/bin/bash
# The test suite: each harness compiles the shipped sources it guards. See docs/testing.md.

set -uo pipefail

# Absolute: the workers re-enter this script after the cd, where a relative $0 would not resolve.
SELF="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
cd "$(dirname "$0")/.." || exit 1

BIN="${TMPDIR:-/tmp}/tachy-harness"
mkdir -p "$BIN"

# `--exec` is the worker half: xargs re-enters here once per queued harness.
if [ "${1:-}" = "--exec" ]; then
    shift
    name=$1 opt=$2
    shift 2
    : > "$BIN/$name.running"
    trap 'rm -f "$BIN/$name.running" "$BIN/$name.time"' EXIT
    fail() {
        printf '\033[31mFAIL\033[0m  %-25s %s\n' "$name" "$1"
        : > "$BIN/$name.failed"
        exit 0
    }
    TIMEFORMAT=%1R
    if ! compiled=$( { time swiftc -swift-version 6 "$opt" "$@" "Tests/$name.swift" -o "$BIN/$name" > "$BIN/$name.log" 2>&1; } 2>&1 ); then
        fail "did not compile"
    fi
    { time "$BIN/$name" > "$BIN/$name.log" 2>&1; } 2> "$BIN/$name.time" &
    pid=$!
    # macOS ships no `timeout`, so the worker polls; a wedged harness must fail, not stall.
    ticks=0
    while kill -0 "$pid" 2>/dev/null; do
        if [ "$ticks" -ge $((TACHY_TEST_TIMEOUT * 5)) ]; then
            { pkill -KILL -P "$pid"; kill -KILL "$pid"; wait "$pid"; } 2>/dev/null
            printf '\n[run-tests] killed after %ss without finishing\n' "$TACHY_TEST_TIMEOUT" >> "$BIN/$name.log"
            fail "timed out after ${TACHY_TEST_TIMEOUT}s"
        fi
        ticks=$((ticks + 1))
        sleep 0.2
    done
    wait "$pid"
    status=$?
    took=$(< "$BIN/$name.time")
    if [ "$status" -gt 128 ]; then fail "crashed (signal $((status - 128))) after ${took}s"; fi
    if [ "$status" -ne 0 ]; then fail "assertion failed after ${took}s"; fi
    printf '\033[32mok\033[0m    %-25s %5ss  \033[2m(compile %ss)\033[0m\n' "$name" "$took" "$compiled"
    exit 0
fi

failed=()
ran=0
only="${1:-}"

# `--index` feeds harness compile commands to .compile, as xcodebuild never compiles Tests/.
emit_db=0
DB="${TMPDIR:-/tmp}/tachy-compile-db.json"
if [ "$only" = "--index" ]; then
    emit_db=1
    only=""
    printf '[' > "$DB"
fi

QUEUE="$BIN/queue"
# `--index` queues nothing, so it must never reset the state of a suite already running.
if [ "$emit_db" -eq 0 ]; then
    # Queue, logs and verdicts are shared by path, so a second suite in this $TMPDIR waits its turn.
    if [ -z "${TACHY_SUITE_LOCKED:-}" ]; then
        export TACHY_SUITE_LOCKED=1
        lockf -k -t 0 "$BIN/suite.lock" true 2>/dev/null || echo "Waiting for the suite already running…" >&2
        exec lockf -k "$BIN/suite.lock" "$SELF" "$@"
    fi
    : > "$QUEUE"
    rm -f "$BIN"/*.failed "$BIN"/*.running
fi

# `slow` dispatches in the first wave; `index` only claims editor flags for a hand-run harness.
run() {
    local opt=-Onone pri=1 index_only=0
    while :; do
        case "$1" in
            slow)  pri=0; shift;;
            -O)    opt=-O; shift;;
            index) index_only=1; shift;;
            *)     break;;
        esac
    done
    local name=$1
    shift
    if [ -n "$only" ] && [ "$name" != "$only" ]; then return 0; fi
    # CI's virtual Macs have no Vision text recognition or window server; those harnesses run locally.
    case " ${TACHY_TEST_SKIP:-} " in
        *" $name "*) printf '\033[33mSKIP\033[0m  %-25s %s\n' "$name" "listed in TACHY_TEST_SKIP"; return 0;;
    esac
    if [ "$index_only" -eq 1 ] && [ "$emit_db" -eq 0 ]; then return 0; fi
    ran=$((ran + 1))

    # Absolute paths: sourcekit-lsp ignores `directory` for relative arguments and indexes nothing.
    if [ "$emit_db" -eq 1 ]; then
        local sources=()
        for source in "$@" "Tests/$name.swift"; do sources+=("$PWD/$source"); done
        [ "$ran" -gt 1 ] && printf ',' >> "$DB"
        printf '{"directory":"%s","command":"swiftc -swift-version 6 -sdk %s' \
            "$PWD" "$(xcrun --show-sdk-path --sdk macosx)" >> "$DB"
        printf ' %s' "${sources[@]}" >> "$DB"
        # Only `Tests/` files: `.compile` is last-wins, so a shipped source keeps the app's command.
        local claimed=""
        for source in "${sources[@]}"; do
            case "$source" in *"/Tests/"*) claimed="$claimed${claimed:+,}\"$source\"";; esac
        done
        printf '","files":[%s]}' "$claimed" >> "$DB"
        return 0
    fi

    # xargs splits the queue on whitespace, so no harness source path may contain a space.
    # No trailing blank: `xargs -L1` would join a sourceless harness to the next line.
    printf '%s %s %s%s\n' "$pri" "$name" "$opt" "${*:+ $*}" >> "$QUEUE"
}

L=Tachy/Features/Launcher/Model
run slow -O FuzzTests      $L/SearchRelevance.swift $L/ScriptRomanization.swift \
                           $L/LauncherMatch.swift $L/EntryNaming.swift $L/LauncherOrder.swift \
                           $L/LauncherRankingStore.swift $L/LauncherSuggestions.swift
run RankingTests           $L/SearchRelevance.swift $L/ScriptRomanization.swift \
                           $L/LauncherMatch.swift $L/LauncherRankingStore.swift
run ScopesTests            $L/SearchScopes.swift
run AIEndpointPolicyTests  Tachy/Features/AI/Model/AIEndpointPolicy.swift \
                           Tachy/Features/AI/Model/AISecretBinding.swift \
                           Tachy/Features/AI/Model/ChatLinkPolicy.swift
run AppNameTests           Tachy/Platform/AppDisplayName.swift \
                           Tachy/Platform/BundleLocalization.swift \
                           $L/SearchRelevance.swift
run FavoritesTests         $L/FavoriteSlots.swift
run AppInstallationTests   $L/SearchRelevance.swift $L/ScriptRomanization.swift \
                           $L/LauncherMatch.swift $L/EntryNaming.swift $L/LauncherOrder.swift \
                           $L/LauncherRankingStore.swift $L/LauncherSuggestions.swift $L/SearchScopes.swift \
                           Tachy/Features/Launcher/Service/AppIndex.swift \
                           Tachy/Features/Launcher/Service/AppLauncher.swift \
                           Tachy/Features/Launcher/Service/RunningAppsMonitor.swift \
                           Tachy/Features/Launcher/Service/FavoritesStore.swift \
                           Tachy/Features/Launcher/Service/AliasStore.swift \
                           Tachy/Features/Launcher/Service/VisibilityStore.swift \
                           Tachy/Features/Launcher/Service/BundleNameCache.swift \
                           Tachy/Platform/AppDisplayName.swift Tachy/Platform/BundleLocalization.swift \
                           Tachy/Platform/SystemLanguages.swift \
                           Tachy/Platform/Images/FileIconStamp.swift Tachy/Platform/Memo.swift \
                           Tachy/Platform/Signposts.swift Tachy/Platform/NotificationToken.swift \
                           Tachy/Platform/LocalizedResource.swift \
                           Tachy/DesignSystem/IconTint.swift
run LauncherFileTests      $L/LauncherFileFormat.swift \
                           Tachy/Features/Settings/Model/SettingsFileJSON.swift
run LauncherSettingsFileTests \
                           $L/LauncherFileFormat.swift $L/CommandID.swift $L/CommandCatalog.swift \
                           Tachy/Features/Launcher/Service/LauncherSettingsFile.swift \
                           Tachy/Features/Launcher/Service/AliasStore.swift \
                           Tachy/Features/Launcher/Service/VisibilityStore.swift \
                           Tachy/Features/Settings/SettingsTab.swift \
                           Tachy/Features/Settings/Model/*.swift \
                           Tachy/Features/HotKeys/Service/HotKeySettingsFile.swift \
                           Tachy/Features/HotKeys/Service/KeyShortcut.swift \
                           Tachy/Features/HotKeys/Model/HotKeyAction.swift \
                           Tachy/Features/HotKeys/Model/HotKeyBinding.swift \
                           Tachy/Features/HotKeys/Model/HotKeySpelling.swift \
                           Tachy/Features/HotKeys/Model/DoubleTapModifier.swift \
                           Tachy/Features/HotKeys/Model/ModifierKey.swift \
                           Tachy/Features/HotKeys/Model/HyperKey.swift \
                           Tachy/Features/HotKeys/Model/HIDKeyMapping.swift \
                           Tachy/Platform/ASCIIKeyboardLayout.swift \
                           Tachy/Features/QuickActions/Model/BuiltInQuickAction.swift \
                           Tachy/Features/Clipboard/Model/LinkDestination.swift \
                           Tachy/Features/SystemActions/Model/SystemAction.swift \
                           Tachy/Features/Snippets/Model/Snippet.swift \
                           Tachy/Platform/LocalizedResource.swift \
                           Tachy/DesignSystem/IconTint.swift
run CalcTests              Tachy/Features/Calculator/Model/*.swift
run index CalcPerformanceTests Tachy/Features/Calculator/Model/*.swift
run ClipboardTests         Tachy/Features/Clipboard/Model/ClipboardStore.swift \
                           Tachy/Features/Clipboard/Model/ClipboardPayloadPolicy.swift \
                           Tachy/Platform/Images/ImageDerivative.swift \
                           Tachy/Features/Clipboard/Model/ClipboardFilter.swift \
                           Tachy/Features/Clipboard/Model/ClipboardFileKind.swift \
                           Tachy/Features/Clipboard/Model/ColorValue.swift \
                           Tachy/Features/Clipboard/Model/ColorFormat.swift \
                           Tachy/Features/Clipboard/Model/ColorSpaces.swift
run ClipboardCoordinatorTests Tachy/Features/Clipboard/UI/ClipboardCoordinator.swift \
                           Tachy/Features/Clipboard/Model/*.swift \
                           Tachy/Platform/Images/ImageDerivative.swift \
                           Tachy/Palette/PaletteState.swift Tachy/Palette/PaletteMode.swift \
                           Tachy/Palette/HoverArming.swift
run ClipboardThumbnailTests Tachy/Features/Clipboard/Model/ClipboardStore.swift \
                           Tachy/Features/Clipboard/Model/ClipboardPayloadPolicy.swift \
                           Tachy/Platform/Images/ImageDerivative.swift \
                           Tachy/Features/Clipboard/Model/ClipboardFilter.swift \
                           Tachy/Features/Clipboard/Model/ClipboardFileKind.swift \
                           Tachy/Features/Clipboard/Model/ColorValue.swift \
                           Tachy/Features/Clipboard/Model/ColorFormat.swift \
                           Tachy/Features/Clipboard/Model/ColorSpaces.swift \
                           Tachy/Platform/ProcessExit.swift Tachy/Platform/HelperExchange.swift \
                           Tachy/Platform/Images/ImageCopier.swift \
                           Tachy/Platform/Images/ImageThumbnail.swift \
                           Tachy/Platform/Images/ThumbnailCache.swift
run ClipboardSearchTests   Tachy/Features/Clipboard/Model/*.swift Tachy/Platform/Images/ImageDerivative.swift
run PasteSequenceTests     Tachy/Features/Clipboard/Model/*.swift Tachy/Platform/Images/ImageDerivative.swift
run ClipboardPolicyTests   Tachy/Features/Clipboard/Model/ClipboardCapturePolicy.swift \
                           Tachy/Features/Clipboard/Model/ClipOpenPolicy.swift \
                           Tachy/Features/Clipboard/Model/ClipboardPayloadPolicy.swift \
                           Tachy/Features/Clipboard/Model/HTMLPlainText.swift
run ClipboardHelperFrameTests Tachy/Features/Clipboard/Model/ClipboardHelperFrame.swift \
                           Tachy/Features/Clipboard/Model/ClipboardPayloadPolicy.swift
run ClipboardTextTests     Tachy/Features/Clipboard/Model/*.swift Tachy/Platform/Images/ImageDerivative.swift \
                           Tachy/Features/Clipboard/Service/ClipboardTextExtractor.swift \
                           Tachy/Features/Clipboard/Service/ClipboardTextIndexer.swift \
                           Tachy/Features/Clipboard/Service/ClipboardTextWorker.swift \
                           Tachy/Platform/ProcessExit.swift Tachy/Platform/HelperExchange.swift \
                           Tachy/Platform/Images/ImageCopier.swift
run PasteboardTests        Tachy/Platform/PasteboardFiles.swift \
                           Tachy/Features/Clipboard/Model/ClipboardStore.swift \
                           Tachy/Features/Clipboard/Model/ClipboardPayloadPolicy.swift \
                           Tachy/Platform/Images/ImageDerivative.swift \
                           Tachy/Features/Clipboard/Model/ClipboardFilter.swift \
                           Tachy/Features/Clipboard/Model/ClipboardFileKind.swift \
                           Tachy/Features/Clipboard/Model/ColorValue.swift \
                           Tachy/Features/Clipboard/Model/ColorFormat.swift \
                           Tachy/Features/Clipboard/Model/ColorSpaces.swift \
                           Tachy/Features/Clipboard/Service/ClipboardManager.swift \
                           Tachy/Features/Clipboard/Model/HTMLPlainText.swift \
                           Tachy/Features/Clipboard/Model/ClipboardCapturePolicy.swift \
                           Tachy/Features/Clipboard/Service/Paster.swift
run index ClipboardFilePerformanceTests \
                           Tachy/Platform/PasteboardFiles.swift \
                           Tachy/Features/Clipboard/Model/ClipboardStore.swift \
                           Tachy/Features/Clipboard/Model/ClipboardPayloadPolicy.swift \
                           Tachy/Platform/Images/ImageDerivative.swift \
                           Tachy/Features/Clipboard/Model/ClipboardFilter.swift \
                           Tachy/Features/Clipboard/Model/ClipboardFileKind.swift \
                           Tachy/Features/Clipboard/Model/ColorValue.swift \
                           Tachy/Features/Clipboard/Model/ColorFormat.swift \
                           Tachy/Features/Clipboard/Model/ColorSpaces.swift \
                           Tachy/Features/Clipboard/Service/ClipboardManager.swift \
                           Tachy/Features/Clipboard/Model/HTMLPlainText.swift \
                           Tachy/Features/Clipboard/Model/ClipboardCapturePolicy.swift
run index ClipboardThumbnailPerformanceTests \
                           Tachy/Features/Clipboard/Model/ClipboardHelperFrame.swift \
                           Tachy/Features/Clipboard/Model/ClipboardPayloadPolicy.swift \
                           Tachy/Platform/ProcessExit.swift Tachy/Platform/HelperExchange.swift \
                           Tachy/Platform/Images/ImageCopier.swift \
                           Tachy/Platform/Images/ImageThumbnail.swift \
                           Tachy/Platform/Images/ImageDerivative.swift \
                           Tachy/Platform/Images/ThumbnailCache.swift
run SecurityBoundaryTests
run AppearanceTests        Tachy/Platform/Appearance.swift \
                           Tachy/DesignSystem/Theme.swift \
                           Tachy/DesignSystem/InterfaceMetrics.swift \
                           Tachy/Features/Settings/AppAppearance.swift \
                           Tachy/Platform/Images/SystemIconTheme.swift \
                           Tachy/DesignSystem/IconTint.swift
run LanguageTests          Tachy/Features/Settings/AppLanguage.swift
run LocalizedResourceTests Tachy/Platform/LocalizedResource.swift
run RelaunchTests          Tachy/App/AppDelegate.swift Tachy/Platform/RelaunchRunner.swift
run InterfaceSizeTests     Tachy/Platform/Appearance.swift \
                           Tachy/DesignSystem/Theme.swift \
                           Tachy/Platform/Images/SystemIconTheme.swift \
                           Tachy/DesignSystem/InterfaceMetrics.swift \
                           Tachy/Features/Settings/InterfaceSize.swift \
                           Tachy/DesignSystem/IconTint.swift
run PalettePlacementTests  Tachy/Platform/Appearance.swift \
                           Tachy/DesignSystem/Theme.swift \
                           Tachy/Platform/Images/SystemIconTheme.swift \
                           Tachy/DesignSystem/InterfaceMetrics.swift \
                           Tachy/Features/Settings/InterfaceSize.swift \
                           Tachy/Palette/PalettePlacement.swift \
                           Tachy/DesignSystem/IconTint.swift
run PaletteMenuClickTests  Tachy/Platform/Appearance.swift \
                           Tachy/DesignSystem/Theme.swift \
                           Tachy/Platform/Images/SystemIconTheme.swift \
                           Tachy/Platform/WindowLevel.swift \
                           Tachy/Platform/NotificationToken.swift \
                           Tachy/DesignSystem/Interaction/KeyboardFocus.swift \
                           Tachy/DesignSystem/Interaction/Motion.swift \
                           Tachy/DesignSystem/Interaction/AnimatedPanel.swift \
                           Tachy/Palette/PalettePanel.swift \
                           Tachy/DesignSystem/IconTint.swift
run FormInputTests         Tachy/Platform/Appearance.swift \
                           Tachy/DesignSystem/Theme.swift \
                           Tachy/Platform/Images/SystemIconTheme.swift \
                           Tachy/DesignSystem/InterfaceMetrics.swift \
                           Tachy/DesignSystem/FormTextInput.swift \
                           Tachy/DesignSystem/FormTextArea.swift \
                           Tachy/DesignSystem/IconTint.swift
run ScrollRevealTests      Tachy/DesignSystem/Scrolling/SelectionReveal.swift
run RedactionTests         Tachy/DesignSystem/RedactedPlaceholder.swift
run KeyboardFocusTests     Tachy/DesignSystem/Interaction/KeyboardFocus.swift
run CommandEscapeTapTests  Tachy/Palette/CommandEscapeTap.swift
run PaletteEscapeTests     Tachy/Palette/PaletteMode.swift \
                           Tachy/Palette/PaletteEscapeAction.swift \
                           Tachy/Palette/CommandEscapeTap.swift \
                           Tachy/Features/Settings/EscapeKeyBehavior.swift
run PaletteNavigationTests Tachy/Palette/PaletteState.swift \
                           Tachy/Palette/PaletteMode.swift \
                           Tachy/Palette/HoverArming.swift \
                           Tachy/Features/Clipboard/Model/ClipboardStore.swift \
                           Tachy/Features/Clipboard/Model/ClipboardPayloadPolicy.swift \
                           Tachy/Platform/Images/ImageDerivative.swift \
                           Tachy/Features/Clipboard/Model/ClipboardFilter.swift \
                           Tachy/Features/Clipboard/Model/ClipboardFileKind.swift \
                           Tachy/Features/Clipboard/Model/ColorValue.swift \
                           Tachy/Features/Clipboard/Model/ColorFormat.swift \
                           Tachy/Features/Clipboard/Model/ColorSpaces.swift
run PaletteFilterTests     Tachy/Palette/PaletteMode.swift \
                           Tachy/Palette/PaletteFilterAction.swift
run ActionMenuSearchTests  Tachy/Palette/ActionMenuSearchQuery.swift \
                            Tachy/Features/Launcher/Model/SearchRelevance.swift
run PaletteShortcutTests   Tachy/Palette/PaletteShortcut.swift
run ASCIILayoutTests       Tachy/Platform/ASCIIKeyboardLayout.swift
run PaletteTabTests        Tachy/Palette/PaletteMode.swift \
                           Tachy/Palette/PaletteTabAction.swift
run CompactBarTests        Tachy/Features/Launcher/Model/CompactBarSelection.swift \
                           Tachy/Features/Settings/AppSettingsKey.swift \
                           Tachy/Features/Settings/Model/*.swift \
                           Tachy/Features/Launcher/Model/CommandID.swift \
                           Tachy/Features/HotKeys/Model/HotKeyAction.swift \
                           Tachy/Features/QuickActions/Model/QuickAction.swift \
                           Tachy/Features/QuickActions/Model/BuiltInQuickAction.swift \
                           Tachy/Features/QuickActions/Model/CustomQuickAction.swift \
                           Tachy/Features/SystemActions/Model/SystemAction.swift \
                           Tachy/Features/Snippets/Model/Snippet.swift \
                           Tachy/Platform/LocalizedResource.swift \
                           Tachy/DesignSystem/IconTint.swift
run FallbackTests          Tachy/Features/Launcher/Model/Fallback.swift \
                           Tachy/Features/Launcher/Model/CommandID.swift \
                           Tachy/Features/HotKeys/Model/HotKeyAction.swift \
                           Tachy/Features/QuickActions/Model/QuickAction.swift \
                           Tachy/Features/QuickActions/Model/BuiltInQuickAction.swift \
                           Tachy/Features/QuickActions/Model/CustomQuickAction.swift \
                           Tachy/Features/SystemActions/Model/SystemAction.swift \
                           Tachy/Features/Snippets/Model/Snippet.swift \
                           Tachy/Platform/LocalizedResource.swift \
                           Tachy/DesignSystem/IconTint.swift
run PipeFramingTests      Tachy/Platform/PipeFraming.swift Tachy/Platform/ProcessLink.swift \
                           Tachy/Platform/ProcessExit.swift Tachy/App/ProcessRole.swift \
                           Tachy/App/ProcessLink+Role.swift Tachy/Platform/LaunchedExecutable.swift
run SharedStateMirrorTests Tachy/App/SharedStateMirror.swift Tachy/App/ProcessRole.swift \
                           Tachy/Platform/NotificationToken.swift
run HotKeyTests            Tachy/Features/HotKeys/Model/DoubleTapModifier.swift \
                           Tachy/Features/HotKeys/Model/ModifierKey.swift \
                           Tachy/Features/HotKeys/Model/ModifierKeyDetector.swift \
                           Tachy/Features/HotKeys/Model/DoubleTapDetector.swift \
                           Tachy/Features/HotKeys/Model/HotKeyBinding.swift \
                           Tachy/Features/HotKeys/Model/HotKeySpelling.swift \
                           Tachy/Features/HotKeys/Model/HyperKey.swift \
                           Tachy/Features/HotKeys/Model/HIDKeyMapping.swift \
                           Tachy/Platform/ASCIIKeyboardLayout.swift \
                           Tachy/Features/HotKeys/Service/KeyShortcut.swift \
                           Tachy/Features/HotKeys/Model/HotKeyAction.swift \
                           Tachy/Features/QuickActions/Model/QuickAction.swift \
                           Tachy/Features/QuickActions/Model/BuiltInQuickAction.swift \
                           Tachy/Features/QuickActions/Model/CustomQuickAction.swift \
                           Tachy/Features/Launcher/Model/CommandID.swift \
                           Tachy/Features/SystemActions/Model/SystemAction.swift \
                           Tachy/Features/Snippets/Model/Snippet.swift \
                           Tachy/Platform/LocalizedResource.swift \
                           Tachy/DesignSystem/IconTint.swift
run CalloutTests           Tachy/Platform/Appearance.swift \
                           Tachy/DesignSystem/Theme.swift \
                           Tachy/Platform/Images/SystemIconTheme.swift \
                           Tachy/DesignSystem/InterfaceMetrics.swift \
                           Tachy/Features/HotKeys/UI/CalloutPlacement.swift \
                           Tachy/DesignSystem/IconTint.swift
run IconCacheTests         Tachy/Platform/Appearance.swift \
                           Tachy/Platform/Images/IconCache.swift \
                           Tachy/Platform/Images/SystemIconTheme.swift \
                           Tachy/DesignSystem/IconTint.swift
run EntryIconTests         Tachy/Platform/Appearance.swift \
                           Tachy/Platform/Images/IconCache.swift \
                           Tachy/Platform/Images/SystemIconTheme.swift \
                           Tachy/Platform/Images/FileIconStamp.swift \
                           Tachy/DesignSystem/IconTint.swift
run SystemActionTests      Tachy/Features/SystemActions/Model/SystemAction.swift \
                           Tachy/Platform/LocalizedResource.swift \
                           Tachy/DesignSystem/IconTint.swift
run MicrophoneMuteTests    Tachy/Features/SystemActions/Service/SystemActionFailure.swift \
                           Tachy/Features/SystemActions/Service/SystemActionRunner+Microphone.swift
run VolumeTests            Tachy/Features/SystemActions/Model/VolumeLevel.swift
run slow SnippetsTests     Tachy/Platform/NotificationToken.swift \
                           Tachy/Platform/HealthTicker.swift \
                           Tachy/Platform/AccessibilityText.swift \
                           Tachy/Features/Snippets/Model/*.swift \
                           Tachy/Features/Snippets/Service/*.swift \
                           Tachy/Features/Snippets/UI/SnippetEditorSession.swift \
                           Tachy/Features/Snippets/UI/SnippetArgumentsState.swift \
                           Tachy/Features/TextInjection/Service/*.swift
run HyperKeyEngineTests    Tachy/Features/HotKeys/Model/HyperKeyEngine.swift \
                           Tachy/Features/HotKeys/Model/PhysicalHyperKeyPress.swift \
                           Tachy/Features/HotKeys/Model/HyperKey.swift \
                           Tachy/Features/HotKeys/Model/HIDKeyMapping.swift \
                           Tachy/Features/HotKeys/Model/ModifierKey.swift \
                           Tachy/Features/HotKeys/Model/DoubleTapModifier.swift \
                           Tachy/Features/HotKeys/Model/HotKeyBinding.swift \
                           Tachy/Features/HotKeys/Service/KeyShortcut.swift \
                           Tachy/Platform/ASCIIKeyboardLayout.swift
run HyperKeyTests          Tachy/Features/HotKeys/Model/HIDKeyMapping.swift \
                           Tachy/Features/HotKeys/Model/HyperKeyConflictPolicy.swift \
                           Tachy/Features/HotKeys/Service/KeyboardRemapper.swift \
                           Tachy/Features/HotKeys/Service/RemapInstanceLock.swift \
                           Tests/HyperKeyFixtures.swift
run HotKeyDispatchTests    Tachy/Features/HotKeys/Model/DoubleTapModifier.swift \
                           Tachy/Features/HotKeys/Model/ModifierKey.swift \
                           Tachy/Features/HotKeys/Model/HotKeyBinding.swift \
                           Tachy/Features/HotKeys/Model/HyperKey.swift \
                           Tachy/Features/HotKeys/Model/HIDKeyMapping.swift \
                           Tachy/Features/HotKeys/Model/HotKeyAction.swift \
                           Tachy/Features/HotKeys/Service/KeyShortcut.swift \
                           Tachy/Features/HotKeys/Service/HotKeyManager.swift \
                           Tachy/Platform/ASCIIKeyboardLayout.swift \
                           Tests/HotKeyDispatchFixtures.swift
run SettingsFileTests      Tachy/Features/Settings/Model/*.swift \
                           Tachy/Features/Settings/Service/SettingsFileMonitor.swift \
                           Tachy/Features/Settings/Service/SettingsFileRepository.swift \
                           Tachy/Platform/AppPaths.swift
run PrivacySettingsSealTests Tachy/Features/Settings/PrivacySettingsSeal.swift \
                           Tachy/Features/Settings/AppSettingsKey.swift \
                           Tachy/Features/Clipboard/Model/ClipboardCapturePolicy.swift \
                           Tachy/Features/Clipboard/Model/ClipboardStore.swift \
                           Tachy/Features/Clipboard/Model/ClipboardPayloadPolicy.swift \
                           Tachy/Platform/Images/ImageDerivative.swift \
                           Tachy/Features/Clipboard/Model/ClipboardFilter.swift \
                           Tachy/Features/Clipboard/Model/ClipboardFileKind.swift \
                           Tachy/Features/Clipboard/Model/ColorValue.swift \
                           Tachy/Features/Clipboard/Model/ColorFormat.swift \
                           Tachy/Features/Clipboard/Model/ColorSpaces.swift
run SettingsHistoryTests   Tachy/Features/Settings/SettingsTab.swift \
                           Tachy/Features/Settings/SettingsHistory.swift \
                           Tachy/Features/Settings/SettingsAnchor.swift \
                           Tachy/Features/Settings/SettingsNavigationState.swift \
                           Tachy/Features/Settings/SettingsSearchCatalog.swift \
                           $L/SearchRelevance.swift \
                           Tachy/Platform/LocalizedResource.swift \
                           Tachy/DesignSystem/IconTint.swift
run AIProviderTests        Tachy/Features/Settings/AppSettingsKey.swift \
                           Tachy/Features/AI/Model/*.swift \
                           Tachy/Features/AI/Settings/AISettingsStore.swift
run AIChatTests            Tachy/Features/AI/Model/AIRequest.swift \
                           Tachy/Features/AI/Model/AIConnection.swift \
                           Tachy/Features/AI/Model/AIEndpointPolicy.swift \
                           Tachy/Features/AI/Model/AIConversationOpenPolicy.swift \
                           Tachy/Features/AI/Model/AppleIntelligence.swift \
                           Tachy/Features/AI/Model/AIAttachmentPolicy.swift \
                           Tachy/Features/AI/Model/AIRetention.swift \
                           Tachy/Features/AI/Model/ChatMessage.swift \
                           Tachy/Features/AI/Model/ChatSession.swift \
                           Tachy/Features/AI/Model/ChatPreset.swift \
                           Tachy/Features/AI/Model/ChatChoices.swift \
                           Tachy/Features/AI/Model/ChatReferences.swift \
                           Tachy/Features/AI/Model/ChatTitle.swift \
                           Tachy/Features/AI/Model/ChatFind.swift \
                           Tachy/Features/AI/Model/ChatCitations.swift \
                           Tachy/Features/AI/Model/MarkdownBlock.swift \
                           Tachy/Features/AI/Model/MarkdownMath.swift \
                           Tachy/Features/AI/Model/MathFormula.swift \
                           Tachy/Features/AI/Model/MathNode.swift \
                           Tachy/Features/AI/Model/MathSymbolCatalog.swift \
                           Tachy/Features/AI/Service/AIProvider.swift \
                           Tachy/Features/AI/Service/ChatHistoryStore.swift \
                           Tachy/Features/AI/UI/AIChatState.swift \
                           Tachy/Features/AI/UI/AIChatSurfacesState.swift \
                           Tachy/Features/AI/UI/ChatFindState.swift
run AIResponsesTests       Tachy/Features/AI/Model/AIConnection.swift \
                           Tachy/Features/AI/Model/AIEndpointPolicy.swift \
                           Tachy/Features/AI/Model/AppleIntelligence.swift \
                           Tachy/Features/AI/Model/AIModelDiscovery.swift \
                           Tachy/Features/AI/Model/AIRequest.swift \
                           Tachy/Features/AI/Model/AIRequestBody.swift \
                           Tachy/Features/AI/Model/AIStreamDecoder.swift \
                           Tachy/Features/AI/Model/AIResponsesDecoder.swift \
                           Tachy/Features/AI/Model/ChatReferences.swift \
                           Tachy/Features/AI/Model/AIThinkTagDecoder.swift \
                           Tachy/Features/AI/Model/AIProviderFailure.swift \
                           Tachy/Features/AI/Service/AIProvider.swift
run ChatMarkdownTests      Tachy/Platform/Appearance.swift \
                           Tachy/DesignSystem/Theme.swift \
                           Tachy/Platform/Images/SystemIconTheme.swift \
                           Tachy/DesignSystem/InterfaceMetrics.swift \
                           Tachy/Features/Settings/InterfaceSize.swift \
                           Tachy/Features/AI/Model/AIRequest.swift \
                           Tachy/Features/AI/Model/ChatMessage.swift \
                           Tachy/Features/AI/Model/ChatChoices.swift \
                           Tachy/Features/AI/Model/ChatReferences.swift \
                           Tachy/Features/AI/Model/ChatCitations.swift \
                           Tachy/Features/AI/Model/ChatFind.swift \
                           Tachy/Features/AI/Model/MarkdownBlock.swift \
                           Tachy/Features/AI/Model/MarkdownMath.swift \
                           Tachy/Features/AI/Model/MathFormula.swift \
                           Tachy/Features/AI/Model/MathNode.swift \
                           Tachy/Features/AI/Model/MathSymbolCatalog.swift \
                           Tachy/Features/AI/Model/SyntaxGrammar.swift \
                           Tachy/Features/AI/Model/SyntaxHighlighter.swift \
                           Tachy/Features/AI/Model/SyntaxStructuredLexers.swift \
                           Tachy/Features/AI/UI/ChatTextHighlight.swift \
                           Tachy/Features/AI/UI/ChatMarkdownRenderer.swift \
                           Tachy/Features/AI/Model/ChatLinkPolicy.swift \
                           Tachy/Features/AI/UI/MathAttachmentCell.swift \
                           Tachy/Features/AI/UI/MathBox.swift \
                           Tachy/Features/AI/UI/MathFont.swift \
                           Tachy/Features/AI/UI/MathLayoutEngine.swift \
                           Tachy/DesignSystem/IconTint.swift
run SyntaxHighlightTests   Tachy/Features/AI/Model/SyntaxGrammar.swift \
                           Tachy/Features/AI/Model/SyntaxHighlighter.swift \
                           Tachy/Features/AI/Model/SyntaxStructuredLexers.swift
run -O TextDiffTests       Tachy/Features/QuickActions/Model/TextDiffEngine.swift
run index TextDiffPerformanceTests Tachy/Features/QuickActions/Model/TextDiffEngine.swift
run QuickActionTests       Tachy/Features/Settings/AppSettingsKey.swift \
                           Tachy/Features/AI/Model/AIConnection.swift \
                           Tachy/Features/AI/Model/AIEndpointPolicy.swift \
                           Tachy/Features/AI/Model/AppleIntelligence.swift \
                           Tachy/Features/QuickActions/Model/BuiltInQuickAction.swift \
                           Tachy/Features/QuickActions/Model/CustomQuickAction.swift \
                           Tachy/Features/QuickActions/Model/CustomQuickActionStore.swift \
                           Tachy/Features/QuickActions/Model/QuickAction.swift \
                           Tachy/Features/QuickActions/Model/QuickActionFailure.swift \
                           Tachy/Features/QuickActions/Model/QuickActionPrompt.swift \
                           Tachy/Features/QuickActions/Model/QuickActionSettings.swift \
                           Tachy/Features/QuickActions/Settings/QuickActionSettingsStore.swift \
                           Tachy/Platform/LocalizedResource.swift
run AppleIntelligenceTests Tachy/Features/Settings/AppSettingsKey.swift \
                           Tachy/Features/AI/Model/*.swift \
                           Tachy/Features/AI/Service/AIProvider.swift \
                           Tachy/Features/AI/Service/AppleIntelligenceProvider.swift

if [ "$emit_db" -eq 1 ]; then
    printf ']\n' >> "$DB"
    [ -f .compile ] || echo '[]' > .compile
    node -e '
const fs = require("node:fs");
const [comp, db] = process.argv.slice(1);
const existing = JSON.parse(fs.readFileSync(comp, "utf8"));
const harnesses = JSON.parse(fs.readFileSync(db, "utf8"));
const kept = existing.filter((e) => !(e.files || []).some((f) => f.includes("/Tests/")));
fs.writeFileSync(comp, JSON.stringify([...kept, ...harnesses], null, 1));
console.log(harnesses.length + " harness entries indexed into .compile");
' .compile "$DB"
    exit 0
fi

if [ "$ran" -eq 0 ]; then
    echo "No harness named '$only'." >&2
    exit 2
fi

# `sort -s` is stable, so the slow harnesses lead and everything else keeps its declaration order.
JOBS="${TACHY_TEST_JOBS:-4}"
export TACHY_TEST_TIMEOUT="${TACHY_TEST_TIMEOUT:-300}"
started=$SECONDS

# Numbers each result, and names what is still running whenever the output goes quiet.
report() {
    local finished=0 line asked running file
    while :; do
        asked=$SECONDS
        if IFS= read -r -t 15 line; then
            case "$line" in
                "dispatch "*)
                    [ "$finished" -eq "$ran" ] || return 1
                    return "${line#dispatch }";;
            esac
            finished=$((finished + 1))
            printf '[%*d/%d] %s\n' "${#ran}" "$finished" "$ran" "$line"
            continue
        fi
        # Bash 3.2 returns the same status for a timeout and EOF; only EOF comes back at once.
        if [ $((SECONDS - asked)) -lt 10 ]; then return 1; fi
        running=""
        for file in "$BIN"/*.running; do
            [ -e "$file" ] && running="$running $(basename "$file" .running)"
        done
        printf '        \033[2mstill running after %ds:%s\033[0m\n' $((SECONDS - started)) "$running"
    done
}

dispatch() {
    [ -s "$1" ] || return 0
    sort -s -k1,1n "$1" | cut -d' ' -f2- | xargs -P "$2" -L1 "$SELF" --exec
}

# Without this the suite reports "all passed" whenever dispatch itself dies and no harness ran.
if ! {
    dispatch "$QUEUE" "$JOBS"
    echo "dispatch $?"
} | report; then
    echo "harness dispatch failed; no result below can be trusted" >&2
    exit 1
fi
elapsed=$((SECONDS - started))

# A compiler diagnostic is far longer than PIPE_BUF, so the workers log it and it is replayed here.
while read -r _ name _; do
    if [ -f "$BIN/$name.failed" ]; then failed+=("$name"); fi
done < "$QUEUE"

if [ ${#failed[@]} -gt 0 ]; then
    for name in "${failed[@]}"; do
        printf '\n\033[31m--- %s ---\033[0m\n' "$name"
        cat "$BIN/$name.log"
    done
    printf '\n\033[31mFAILED\033[0m  %d of %d harness(es) failed in %ds: %s\n' \
        "${#failed[@]}" "$ran" "$elapsed" "${failed[*]}" >&2
    exit 1
fi
printf '\n\033[32mPASSED\033[0m  All %d harness(es) passed in %ds.\n' "$ran" "$elapsed"
