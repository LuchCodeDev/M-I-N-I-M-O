"use strict";
// Minimo — Minimizar: la ventana se encoge entera y flota hacia su ícono, sin deformarse.
var minimoMinimizar = {
    time: 300,
    loadConfig: function () {
        minimoMinimizar.time = animationTime(300);
    },
    target: function (w) {
        var icon = w.iconGeometry, geo = w.geometry;
        if (!icon || icon.width === 0 || icon.height === 0) return null;
        var scale = Math.max(0.12, Math.min(icon.width / geo.width, icon.height / geo.height) * 1.6);
        return {
            dx: (icon.x + icon.width / 2) - (geo.x + geo.width / 2),
            dy: (icon.y + icon.height / 2) - (geo.y + geo.height / 2),
            scale: scale
        };
    },
    stop: function (w) {
        if (w.minimoMin !== undefined) { cancel(w.minimoMin); delete w.minimoMin; }
        if (w.minimoUnmin !== undefined) { cancel(w.minimoUnmin); delete w.minimoUnmin; }
    },
    minimized: function (w) {
        if (effects.hasActiveFullScreenEffect) return;
        var t = minimoMinimizar.target(w);
        if (!t) return;
        minimoMinimizar.stop(w);
        w.minimoMin = animate({
            window: w,
            curve: QEasingCurve.InOutQuart,
            duration: minimoMinimizar.time,
            animations: [
                { type: Effect.Scale, from: 1.0, to: t.scale },
                { type: Effect.Translation, from: { value1: 0.0, value2: 0.0 }, to: { value1: t.dx, value2: t.dy } },
                { type: Effect.Opacity, from: 1.0, to: 0.0 }
            ]
        });
    },
    unminimized: function (w) {
        if (effects.hasActiveFullScreenEffect) return;
        var t = minimoMinimizar.target(w);
        if (!t) return;
        minimoMinimizar.stop(w);
        w.minimoUnmin = animate({
            window: w,
            curve: QEasingCurve.OutQuart,
            duration: minimoMinimizar.time,
            animations: [
                { type: Effect.Scale, from: t.scale, to: 1.0 },
                { type: Effect.Translation, from: { value1: t.dx, value2: t.dy }, to: { value1: 0.0, value2: 0.0 } },
                { type: Effect.Opacity, from: 0.0, to: 1.0 }
            ]
        });
    },
    init: function () {
        minimoMinimizar.loadConfig();
        effect.configChanged.connect(minimoMinimizar.loadConfig);
        effects.windowMinimized.connect(minimoMinimizar.minimized);
        effects.windowUnminimized.connect(minimoMinimizar.unminimized);
    }
};
minimoMinimizar.init();
