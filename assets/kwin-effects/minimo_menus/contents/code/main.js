"use strict";
// Minimo — Menús: menús, avisos y ventanas emergentes se deslizan unos píxeles mientras aparecen.
var minimoMenus = {
    inTime: 180,
    outTime: 130,
    loadConfig: function () {
        minimoMenus.inTime = animationTime(180);
        minimoMenus.outTime = animationTime(130);
    },
    isTarget: function (w) {
        if (!w || !w.visible) return false;
        if (w.desktopWindow || w.lockScreen || w.outline || w.inputMethod) return false;
        return w.popupWindow || w.notification || w.criticalNotification || w.onScreenDisplay;
    },
    shift: function (w) { return (w.tooltip ? 4.0 : 8.0); },
    added: function (w) {
        if (!minimoMenus.isTarget(w)) return;
        if (effect.isGrabbed(w, Effect.WindowAddedGrabRole)) return;
        w.setData(Effect.WindowAddedGrabRole, effect);
        w.minimoPop = animate({
            window: w,
            curve: QEasingCurve.OutCubic,
            duration: minimoMenus.inTime,
            animations: [
                { type: Effect.Opacity, from: 0.0, to: 1.0 },
                { type: Effect.Translation, from: { value1: 0.0, value2: -minimoMenus.shift(w) }, to: { value1: 0.0, value2: 0.0 } }
            ]
        });
    },
    closed: function (w) {
        if (!minimoMenus.isTarget(w) || w.skipsCloseAnimation) return;
        if (effect.isGrabbed(w, Effect.WindowClosedGrabRole)) return;
        if (w.minimoPop !== undefined) { cancel(w.minimoPop); delete w.minimoPop; }
        w.setData(Effect.WindowClosedGrabRole, effect);
        animate({
            window: w,
            curve: QEasingCurve.InQuad,
            duration: minimoMenus.outTime,
            animations: [ { type: Effect.Opacity, from: 1.0, to: 0.0 } ]
        });
    },
    init: function () {
        minimoMenus.loadConfig();
        effect.configChanged.connect(minimoMenus.loadConfig);
        effects.windowAdded.connect(minimoMenus.added);
        effects.windowClosed.connect(minimoMenus.closed);
    }
};
minimoMenus.init();
