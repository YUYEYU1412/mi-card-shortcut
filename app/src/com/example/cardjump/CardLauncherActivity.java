package com.example.cardjump;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.widget.Toast;

/**
 * 桌面图标「卡包」：点击后立刻拉起小米卡包首页，然后自己退出。
 * 界面全透明，看起来就像直接打开了卡包。
 */
public class CardLauncherActivity extends Activity {

    private static final String TARGET_PACKAGE = "com.miui.tsmclient";
    private static final String TARGET_DATA =
            "tsmclient://card?type=all&action=com.miui.tsmclient.action.CARD_HOLDER";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        boolean launched = false;
        try {
            Intent intent = new Intent(Intent.ACTION_VIEW);
            intent.setPackage(TARGET_PACKAGE);
            intent.setData(Uri.parse(TARGET_DATA));
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            startActivity(intent);
            launched = true;
        } catch (Exception ignored) {
        }

        if (!launched) {
            try {
                Intent fallback = getPackageManager().getLaunchIntentForPackage(TARGET_PACKAGE);
                if (fallback != null) {
                    fallback.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                    startActivity(fallback);
                    launched = true;
                }
            } catch (Exception ignored) {
            }
        }

        finish();
        overridePendingTransition(0, 0);

        if (!launched) {
            Toast.makeText(getApplicationContext(), "没找到卡包应用", Toast.LENGTH_LONG).show();
        }
    }
}
