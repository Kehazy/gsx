import SwiftUI
import WidgetKit

@main
struct GesaltXWidgetsBundle: WidgetBundle {
    var body: some Widget {
        GesaltLiveActivity()
        // Les widgets d'écran d'accueil / verrouillé (horloge, batterie, météo…)
        // seront ajoutés ici dans l'étape « Widgets ».
    }
}
