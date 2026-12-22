# CROWNFALL Unity CLI experiment

This branch is an isolated experiment based on `unity-migration`. It does not modify `main` or `unity-migration`.

## Purpose

Check whether the pinned Unity Editor 6000.0.51f1 and Android module can be installed on a GitHub Actions runner using Unity's official standalone CLI, without installing the Unity Hub desktop application.

Workflow: `.github/workflows/unity-cli-experiment.yml`

Run it from GitHub Actions -> **CROWNFALL Unity CLI experiment** -> **Run workflow**.

## Important licensing limitation

Installing the Editor without the Hub is not the same as activating a Unity Personal license. Unity's current license documentation says the command-line activation procedure does not apply to Unity Personal; Personal activation is done through Unity Hub. GameCI's Personal workflow also documents a one-time Hub activation to create the `.ulf` file.

The third-party `game-ci/unity-license-activate` project automates browser login with Puppeteer and asks for Unity credentials (and, in its documented workflow, a GitHub token capable of updating secrets). It is not part of Unity's official activation flow. We will not add this to the workflow or ask for credentials until its current code, dependency chain, permissions, and compatibility have been independently reviewed. Never paste Unity credentials or 2FA recovery/authenticator secrets into chat or commit them.

## What a successful run proves

A successful run proves only that the CLI, Editor, and Android module can be installed on the runner without the Unity Hub desktop app. It does NOT prove that Unity can be licensed, that the project imports/compiles, or that an APK can be built.

No project files, gameplay code, or license secrets are changed by this experiment.

