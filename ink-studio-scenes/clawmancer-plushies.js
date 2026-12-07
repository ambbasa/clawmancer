// Official @shapeshift-labs/ink-studio scene module for Clawmancer starter plushie ("곰순이")
// Run locally: npm install && npm run render:plush
module.exports = ({ makeBuilder, makeSculpt, KIT: K }) => ({
  id: 'clawmancer-bear',
  name: 'Clawmancer Plushie — Bear (곰순이)',
  seed: 7,
  build(seed) {
    const B = makeBuilder(seed);
    const S = K.sculpt(makeSculpt(B));
    const bodyMat = { r: [1, 2, 3, 4] };
    const accentMat = { r: [4, 5, 6] };
    const darkMat = { r: [0, 1] };

    // Plush torso & head
    S.ball([0, 0.85, 0], 0.55, bodyMat, { res: 0.11 });
    S.ball([0, 1.48, 0.04], 0.44, bodyMat, { res: 0.10 });
    // Ears
    S.ball([-0.32, 1.84, 0], 0.18, accentMat, { res: 0.09 });
    S.ball([0.32, 1.84, 0], 0.18, accentMat, { res: 0.09 });
    // Arms
    S.ball([-0.52, 0.95, 0.12], 0.18, bodyMat, { res: 0.10 });
    S.ball([0.52, 0.95, 0.12], 0.18, bodyMat, { res: 0.10 });
    // Eyes
    S.ball([-0.15, 1.54, 0.42], 0.06, darkMat, { res: 0.06 });
    S.ball([0.15, 1.54, 0.42], 0.06, darkMat, { res: 0.06 });

    S.bake();
    return B.finish({
      cam: { target: [0, 1.15, 0], dist: 5.5, pitch: 0.25, yaw: 0.35 },
      detail: 14,
    });
  },
});
