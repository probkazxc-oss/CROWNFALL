#if UNITY_EDITOR
using System;
using System.IO;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEngine;

namespace CROWNFALL.Editor
{
    /// <summary>
    /// CI entry point for the Unity migration track.
    /// The workflow checks out the pinned Unity source, copies this file into
    /// Assets/Editor, and calls this method through GameCI.
    /// </summary>
    public static class CrowfallAndroidBuild
    {
        private const string ApplicationId = "com.crownfall.unity";
        private const string BattleScene = "Assets/Scenes/BattleScene.unity";

        public static void PerformBuild()
        {
            try
            {
                ConfigureAndroidPlayer();

                var projectRoot = Path.GetFullPath(Path.Combine(Application.dataPath, ".."));
                var sceneOnDisk = Path.Combine(projectRoot, BattleScene.Replace('/', Path.DirectorySeparatorChar));

                if (!File.Exists(sceneOnDisk))
                    throw new BuildFailedException("Required battle scene was not found: " + sceneOnDisk);

                var outputDirectory = Path.Combine(projectRoot, "Builds", "Android");
                Directory.CreateDirectory(outputDirectory);

                var outputPath = Path.Combine(outputDirectory, "CROWNFALL.apk");
                var options = new BuildPlayerOptions
                {
                    scenes = new[] { BattleScene },
                    locationPathName = outputPath,
                    target = BuildTarget.Android,
                    options = BuildOptions.None
                };

                Debug.Log("[CROWNFALL] Building Android APK: " + outputPath);
                var report = BuildPipeline.BuildPlayer(options);

                if (report.summary.result != BuildResult.Succeeded)
                {
                    throw new BuildFailedException(
                        "Android build failed. Result: " + report.summary.result +
                        "; errors: " + report.summary.totalErrors);
                }

                if (!File.Exists(outputPath) || new FileInfo(outputPath).Length == 0)
                    throw new BuildFailedException("Unity reported success but the APK is missing or empty.");

                Debug.Log("[CROWNFALL] Android APK created. Size: " +
                          new FileInfo(outputPath).Length + " bytes");

                EditorApplication.Exit(0);
            }
            catch (Exception exception)
            {
                Debug.LogException(exception);
                EditorApplication.Exit(1);
            }
        }

        private static void ConfigureAndroidPlayer()
        {
            PlayerSettings.companyName = "CROWNFALL";
            PlayerSettings.productName = "CROWNFALL";
            PlayerSettings.bundleVersion = "0.1.0";
            PlayerSettings.SetApplicationIdentifier(BuildTargetGroup.Android, ApplicationId);

            PlayerSettings.Android.bundleVersionCode = 1;
            PlayerSettings.Android.minSdkVersion = AndroidSdkVersions.AndroidApiLevel23;
            PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARM64;
            PlayerSettings.Android.forceInternetPermission = true;

            // NGO/Unity Transport LAN sockets need Android's INTERNET permission.
            // This does not add a remote backend or make the game depend on internet access.
            PlayerSettings.SetScriptingBackend(
                BuildTargetGroup.Android,
                ScriptingImplementation.IL2CPP);

            EditorUserBuildSettings.buildAppBundle = false;

            var sceneEnabled = false;
            foreach (var scene in EditorBuildSettings.scenes)
            {
                if (scene.enabled && scene.path == BattleScene)
                {
                    sceneEnabled = true;
                    break;
                }
            }

            if (!sceneEnabled)
                throw new BuildFailedException(
                    "BattleScene is not enabled in Project Settings > Build Settings.");
        }
    }
}
#endif
