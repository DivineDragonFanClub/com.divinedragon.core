using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using Dragonstone.GUI.Settings;
using UnityEditor;
using UnityEngine;

namespace Dragonstone
{
    public static class EngageAddressableSettings
    {
        [Serializable]
        private class AddressableSettingsRoot
        {
            public string m_buildTarget;
            public List<AddressableSettingsCatalogLocation> m_CatalogLocations;
        }

        [Serializable]
        private class AddressableSettingsCatalogLocation
        {
            public string m_InternalId;
        }

        /// <summary>Path that contains the catalog and settings files</summary>
        public static string GameRuntimePath { get; private set; }

        public static string GameCatalogLocation { get; private set; }

        /// <summary>Name of the target for the assets (Switch)</summary>
        public static string GameBuildTarget { get; private set; }

        /// <summary>Path to the directory containing the Unity assets</summary>
        public static string GameBuildPath => GameRuntimePath + "/" + GameBuildTarget;

        [InitializeOnLoadMethod]
        private static void InitializeOnLoad()
        {
            // The settings page only stores a path that exists.
            string settingsPath = EditorPrefs.GetString(DivineDragonCoreSettingsProvider.DragonstoneEngageSettingsPathKey, "");
            if (!string.IsNullOrEmpty(settingsPath))
                Initialize(settingsPath);
        }

        public static bool Initialize(string settingsPath)
        {
            if (string.IsNullOrEmpty(settingsPath))
                Debug.Log("Divine Dragon Core settings are not set.");
            else if (!File.Exists(settingsPath))
                Debug.LogError("Engage settings.json not found.");
            else
            {
                AddressableSettingsRoot settings = JsonUtility.FromJson<AddressableSettingsRoot>(File.ReadAllText(settingsPath));
                GameRuntimePath = Path.GetDirectoryName(settingsPath).Replace("\\", "/");
                GameCatalogLocation = settings.m_CatalogLocations.First().m_InternalId.Replace("{UnityEngine.AddressableAssets.Addressables.RuntimePath}", GameRuntimePath);
                GameBuildTarget = settings.m_buildTarget;
                return true;
            }
            GameRuntimePath = GameCatalogLocation = GameBuildTarget = null;
            return false;
        }
    }
}
