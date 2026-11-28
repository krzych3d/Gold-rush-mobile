package com.krzych3d.vaultwars.progress;
import android.app.Activity;
import android.content.Intent;
import android.provider.Settings;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/** Device backup settings; never reads account credentials or requests a login. */
public final class VaultWarsProgress extends GodotPlugin {
    public VaultWarsProgress(Godot godot) { super(godot); }
    @Override public String getPluginName() { return "VaultWarsProgress"; }
    @UsedByGodot public void open_backup_settings() {
        Activity activity = getActivity();
        if (activity == null) return;
        activity.runOnUiThread(() -> {
            for (String action : new String[]{"android.settings.BACKUP_SETTINGS", Settings.ACTION_PRIVACY_SETTINGS, Settings.ACTION_SETTINGS}) {
                try { activity.startActivity(new Intent(action)); return; }
                catch (android.content.ActivityNotFoundException | SecurityException ignored) { }
            }
        });
    }
}
