"""Make the spike's dummy TFLite model (plan 10.3 step 3).

Random weights, but the real input and output shapes and a Conv1D body of
about the size planned in 12.2, so the phone measures a realistic inference
time and proves that tflite_flutter builds and runs with the app's
toolchain. Never used for recognition; replaced by signs.tflite (4.5).

Usage, from the project root:
    ml/.venv/Scripts/python.exe ml/tools/make_spike_model.py
"""

from pathlib import Path

import numpy as np
import tensorflow as tf

WINDOW = 24  # round(1.6 s x 15 Hz), plan 4.2 starting value
FEATURES = 90  # feature version 1, plan 4.4
CLASSES = 9  # "none" plus the 8 core signs, plan 3
SEED = 7

OUT = Path(__file__).resolve().parents[2] / "signvoice" / "assets" / "models" / "spike_dummy.tflite"


def main() -> None:
    tf.keras.utils.set_random_seed(SEED)
    model = tf.keras.Sequential(
        [
            tf.keras.Input(shape=(WINDOW, FEATURES)),
            tf.keras.layers.Conv1D(64, 5, padding="same", activation="relu"),
            tf.keras.layers.Conv1D(64, 5, padding="same", activation="relu"),
            tf.keras.layers.GlobalAveragePooling1D(),
            tf.keras.layers.Dropout(0.05),
            tf.keras.layers.Dense(CLASSES, activation="softmax"),
        ]
    )
    converter = tf.lite.TFLiteConverter.from_keras_model(model)
    tflite = converter.convert()

    interpreter = tf.lite.Interpreter(model_content=tflite)
    interpreter.allocate_tensors()
    inp = interpreter.get_input_details()[0]
    out = interpreter.get_output_details()[0]
    interpreter.set_tensor(inp["index"], np.zeros(inp["shape"], dtype=np.float32))
    interpreter.invoke()
    probs = interpreter.get_tensor(out["index"])
    assert list(inp["shape"]) == [1, WINDOW, FEATURES], inp["shape"]
    assert list(out["shape"]) == [1, CLASSES], out["shape"]
    assert np.isfinite(probs).all() and abs(float(probs.sum()) - 1.0) < 1e-4

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(tflite)
    print(f"{OUT.name}: {len(tflite)} bytes, {model.count_params()} parameters, "
          f"input {inp['shape'].tolist()}, output {out['shape'].tolist()}")


if __name__ == "__main__":
    main()
