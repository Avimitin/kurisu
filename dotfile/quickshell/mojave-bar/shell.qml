//@ pragma UseQApplication

import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: root

    Variants {
        id: barScreens
        model: Quickshell.screens

        delegate: MenuBarWindow {}
    }

    IpcHandler {
        target: "mojaveBar"

        function toggleSpaces(): void {
            const list = barScreens.instances;
            for (let i = 0; i < list.length; i++) {
                const win = list[i];
                if (!NiriState.focusedOutput || win.screenName === NiriState.focusedOutput)
                    win.toggleSpacesBar();
            }
        }

        function closeSpaces(): void {
            const list = barScreens.instances;
            for (let i = 0; i < list.length; i++)
                list[i].closeSpacesBar();
        }

        function togglePowerSaver(): void {
            SystemState.togglePowerSaver();
        }

        function setPowerProfile(profile: string): void {
            SystemState.setPowerProfile(profile);
        }

        function toggleTodo(): void {
            const list = barScreens.instances;
            for (let i = 0; i < list.length; i++) {
                const win = list[i];
                if (!NiriState.focusedOutput || win.screenName === NiriState.focusedOutput)
                    win.toggleTodoPopover();
            }
        }

        function addTodo(text: string): void {
            TodoState.addItem(text, 0);
        }
    }
}
