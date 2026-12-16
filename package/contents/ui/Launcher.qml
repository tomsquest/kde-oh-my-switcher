// Describes and launches an app from its desktop file name.
import org.kde.plasma.plasma5support as Plasma5Support
import "logic.js" as Logic

Plasma5Support.DataSource {
    engine: "apps"

    // {name, iconName}, or undefined
    function infoOf(desktopId) {
        const source = Logic.desktopFile(sources, desktopId);
        if (source) {
            connectSource(source);
        }
        return data[source];
    }

    function launch(desktopId) {
        const source = Logic.desktopFile(sources, desktopId);
        if (!source) {
            console.warn("[oh-my-switcher] cannot launch, no such desktop file: " + desktopId);
            return;
        }
        const service = serviceForSource(source);
        // Plasma declares the service as a mere QObject
        service.startOperationCall(service.operationDescription("launch")); // qmllint disable missing-property
    }
}
