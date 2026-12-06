"use strict";
// Minimo — Ventanas: al abrir suben suavemente mientras aparecen; al cerrar se hunden y se desvanecen.
var minimoVentanas = {
    openTime: 180,
    closeTime: 190,
    loadConfig: function () {
        minimoVentanas.openTime = animationTime(180);
        minimoVentanas.closeTime = animationTime(190);
    },
    isTarget: function (w) {
        if (!w || !w.visible) return false;
        if (w.popupWindow || w.desktopWindow || w.dock || w.splash || w.toolbar || w.outline) return false;
        if (w.lockScreen || w.inputMethod || w.onScreenDisplay || w.notification || w.criticalNotification) return false;
        if (effects.hasActiveFullScreenEffect) return false;
        return w.normalWindow || w.dialog;
    },
    windowAdded: function (w) {
        if (!minimoVentanas.isTarget(w)) return;
        if (effect.isGrabbed(w, Effect.WindowAddedGrabRole)) return;
        w.setData(Effect.WindowAddedGrabRole, effect);
        w.minimoOpen = animate({
            window: w,
            curve: QEasingCurve.OutQuint,     // arranca rápido y frena suave
            duration: minimoVentanas.openTime,
            animations: [
                { type: Effect.Opacity, from: 0.2, to: 1.0 },   // visible desde el primer instante
                { type: Effect.Scale, from: 0.98, to: 1.0 },
                { type: Effect.Translation, from: { value1: 0.0, value2: 10.0 }, to: { value1: 0.0, value2: 0.0 } }
            ]
        });
    },
    windowClosed: function (w) {
        if (!minimoVentanas.isTarget(w) || w.skipsCloseAnimation) return;
        if (effect.isGrabbed(w, Effect.WindowClosedGrabRole)) return;
        if (w.minimoOpen !== undefined) {
            cancel(w.minimoOpen);
            delete w.minimoOpen;
        }
        w.setData(Effect.WindowClosedGrabRole, effect);
        animate({
            window: w,
            curve: QEasingCurve.InCubic,
            duration: minimoVentanas.closeTime,
            animations: [
                { type: Effect.Opacity, from: 1.0, to: 0.0 },
                { type: Effect.Scale, from: 1.0, to: 0.985 },
                { type: Effect.Translation, from: { value1: 0.0, value2: 0.0 }, to: { value1: 0.0, value2: 8.0 } }
            ]
        });
    },
    init: function () {
        minimoVentanas.loadConfig();
        effect.configChanged.connect(minimoVentanas.loadConfig);
        effects.windowAdded.connect(minimoVentanas.windowAdded);
        effects.windowClosed.connect(minimoVentanas.windowClosed);
    }
};
minimoVentanas.init();
