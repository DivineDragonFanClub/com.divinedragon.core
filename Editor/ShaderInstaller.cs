using System.IO;
using UnityEditor;
using UnityEditor.AddressableAssets;
using UnityEngine;

namespace Dragonstone
{
    /// <summary>Copies the package's CustomRP shaders into Assets/Share/CustomRP and makes them addressable, when the payload version changes.</summary>
    [InitializeOnLoad]
    public static class ShaderInstaller
    {
        private const string DestParent = "Assets/Share/CustomRP";
        private const string ShaderDest = DestParent + "/Shaders";
        private const string InstalledVersionFile = DestParent + "/.divine-shader-version";
        private const string PkgRoot = "Packages/com.divinedragon.core/Shaders~/";
        private const string UrpMarker = "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl";
        private const string AddressGroup = "fe";
        private const string AddressPrefix = "CustomRP/Shaders/";

        static ShaderInstaller()
        {
            EditorApplication.delayCall += () => Sync(force: false);
        }

        [MenuItem("Divine Dragon/Reinstall CustomRP Shaders", false, 1600)]
        private static void ForceReinstall() => Sync(force: true);

        private static void Sync(bool force)
        {
            string pkgTree = Path.GetFullPath(PkgRoot + "Shaders");
            if (!Directory.Exists(pkgTree))
                return;

            int payloadVersion = ReadVersion(Path.GetFullPath(PkgRoot + "payload-version.txt"), 1);
            bool installed = Directory.Exists(ShaderDest);
            if (!force && installed && ReadVersion(InstalledVersionFile, 0) >= payloadVersion)
                return;
            if (!File.Exists(Path.GetFullPath(UrpMarker)))
            {
                Debug.LogWarning("[Dragonstone] URP not ready, deferring CustomRP shader install.");
                return;
            }

            if (installed)
                AssetDatabase.DeleteAsset(ShaderDest);
            Directory.CreateDirectory(DestParent);
            CopyDir(pkgTree, ShaderDest);
            File.Copy(Path.GetFullPath(PkgRoot + "Shaders.meta"), ShaderDest + ".meta", true);
            AssetDatabase.Refresh();

            RegisterShaderAddressables();
            try { File.WriteAllText(InstalledVersionFile, payloadVersion.ToString()); }
            catch { }

            Debug.Log(installed
                ? $"[Dragonstone] Updated CustomRP shaders to v{payloadVersion}."
                : $"[Dragonstone] Installed CustomRP shaders (v{payloadVersion}).");
        }

        private static int ReadVersion(string path, int fallback)
        {
            try
            {
                if (File.Exists(path) && int.TryParse(File.ReadAllText(path).Trim(), out int v))
                    return v;
            }
            catch { }
            return fallback;
        }

        private static void CopyDir(string src, string dst)
        {
            Directory.CreateDirectory(dst);
            foreach (string file in Directory.GetFiles(src))
                File.Copy(file, Path.Combine(dst, Path.GetFileName(file)), true);
            foreach (string dir in Directory.GetDirectories(src))
                CopyDir(dir, Path.Combine(dst, Path.GetFileName(dir)));
        }

        private static void RegisterShaderAddressables()
        {
            var settings = AddressableAssetSettingsDefaultObject.Settings;
            var group = settings != null ? settings.FindGroup(AddressGroup) : null;
            if (group == null)
            {
                Debug.LogWarning(settings == null
                    ? "[Dragonstone] No Addressable settings found, skipped shader registration."
                    : $"[Dragonstone] Addressable group '{AddressGroup}' not found, skipped shader registration.");
                return;
            }

            foreach (string path in Directory.GetFiles(ShaderDest, "*.shader", SearchOption.AllDirectories))
            {
                string assetPath = path.Replace('\\', '/');
                string guid = AssetDatabase.AssetPathToGUID(assetPath);
                if (!string.IsNullOrEmpty(guid))
                    settings.CreateOrMoveEntry(guid, group, readOnly: false, postEvent: false).address = AddressPrefix + assetPath.Substring((ShaderDest + "/").Length);
            }
            AssetDatabase.SaveAssets();
        }
    }
}
