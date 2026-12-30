# Technical notes

The release contains a zlib-compressed XOR delta and a JSON manifest. The delta is generated from the exact supported original `data.win`. Large audio and texture sections are copied from the verified original backup, so the release does not redistribute those sections.

The Python manager and the PowerShell installer use the same section layout and final SHA-256 check. Both write a temporary output first and replace the active file only after validation.

The patch is version locked. A changed byte in the original file or an unknown mod causes the installer to stop. The manifest records the previous practice hash when a compatible upgrade is built.

QA uses a separate `VSPTrainingQA` copy and keeps the user's normal save directory out of the test run. The gameplay changes gate score and persistence calls only while Practice Mode is active. Optimization settings are restored when the gameplay room ends.
