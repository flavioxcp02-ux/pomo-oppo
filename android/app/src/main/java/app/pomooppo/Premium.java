package app.pomooppo;

import android.app.Activity;
import android.content.Context;
import android.content.SharedPreferences;
import android.util.Log;

import com.android.billingclient.api.AcknowledgePurchaseParams;
import com.android.billingclient.api.BillingClient;
import com.android.billingclient.api.BillingClientStateListener;
import com.android.billingclient.api.BillingFlowParams;
import com.android.billingclient.api.BillingResult;
import com.android.billingclient.api.PendingPurchasesParams;
import com.android.billingclient.api.ProductDetails;
import com.android.billingclient.api.Purchase;
import com.android.billingclient.api.PurchasesUpdatedListener;
import com.android.billingclient.api.QueryProductDetailsParams;
import com.android.billingclient.api.QueryPurchasesParams;

import org.json.JSONObject;

import java.io.File;
import java.util.Collections;
import java.util.List;

/**
 * Premium on Android: one Google Play purchase (product id "premium", a one-time product) unlocks every pal and
 * palette. People who already used the app before premium existed ("founders") keep everything for free.
 * Mac and Windows have no premium.
 */
final class Premium implements PurchasesUpdatedListener {
    static final String PRODUCT = "premium";
    private static final String TAG = "PomoOppo";

    private final Activity activity;
    private final Runnable changed;  // tells the page (on the UI thread)
    private final SharedPreferences prefs;
    private BillingClient client;
    private volatile ProductDetails details;
    private volatile boolean available, pending;
    private volatile String price = "";

    Premium(Activity activity, Runnable changed) {
        this.activity = activity;
        this.changed = changed;
        this.prefs = activity.getSharedPreferences("premium", Context.MODE_PRIVATE);
    }

    /**
     * Run once, before the page loads. The first time this version starts, anyone who already has saved data
     * used Pomo Oppo before premium existed: they're a founder, for good.
     */
    void checkFounder(File savedData) {
        if (!prefs.contains("founder")) prefs.edit().putBoolean("founder", savedData.exists()).apply();
    }

    // The "test" flags are set only by the test build's buttons (debugSet); Google Play's answer never clears them.
    boolean founder() { return prefs.getBoolean("founder", false) || prefs.getBoolean("testFounder", false); }
    boolean owned() { return prefs.getBoolean("owned", false) || prefs.getBoolean("testOwned", false); }

    /** What the page needs to know, as JSON. */
    String state() {
        try {
            return new JSONObject()
                    .put("owned", owned()).put("founder", founder())
                    .put("available", available).put("price", price).put("pending", pending)
                    .toString();
        } catch (Exception e) {
            return "{}";
        }
    }

    /** Connects to Google Play (again, if the connection dropped) and checks what was bought. */
    void connect() {
        if (client == null) {
            client = BillingClient.newBuilder(activity)
                    .setListener(this)
                    .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
                    .build();
        }
        if (client.isReady()) {
            if (details == null) loadPrice();  // e.g. there was no internet the first time
            refresh();
            return;
        }
        try {
            client.startConnection(new BillingClientStateListener() {
                @Override
                public void onBillingSetupFinished(BillingResult r) {
                    available = r.getResponseCode() == BillingClient.BillingResponseCode.OK;
                    if (!available) Log.i(TAG, "billing unavailable: " + r.getResponseCode() + " " + r.getDebugMessage());
                    if (available) {
                        loadPrice();
                        refresh();
                    }
                    changed.run();
                }

                @Override
                public void onBillingServiceDisconnected() {
                    available = false;  // connect() tries again the next time the app comes to the front
                }
            });
        } catch (Exception e) {
            Log.w(TAG, "billing failed to start", e);
        }
    }

    void end() {
        if (client != null) client.endConnection();
        client = null;
    }

    private void loadPrice() {
        QueryProductDetailsParams params = QueryProductDetailsParams.newBuilder()
                .setProductList(Collections.singletonList(QueryProductDetailsParams.Product.newBuilder()
                        .setProductId(PRODUCT).setProductType(BillingClient.ProductType.INAPP).build()))
                .build();
        client.queryProductDetailsAsync(params, (r, result) -> {
            List<ProductDetails> list = result.getProductDetailsList();
            if (r.getResponseCode() != BillingClient.BillingResponseCode.OK || list == null || list.isEmpty()) {
                Log.i(TAG, "no premium product in Google Play yet: " + r.getDebugMessage());
                return;
            }
            details = list.get(0);
            ProductDetails.OneTimePurchaseOfferDetails offer = details.getOneTimePurchaseOfferDetails();
            price = offer != null ? offer.getFormattedPrice() : "";
            changed.run();
        });
    }

    /** Asks Google Play what this account owns: restores premium after a reinstall, removes it after a refund. */
    private void refresh() {
        client.queryPurchasesAsync(QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.INAPP).build(),
                (r, purchases) -> {
                    if (r.getResponseCode() != BillingClient.BillingResponseCode.OK) return;
                    boolean has = false, waiting = false;
                    for (Purchase p : purchases) {
                        if (!p.getProducts().contains(PRODUCT)) continue;
                        if (p.getPurchaseState() == Purchase.PurchaseState.PURCHASED) { has = true; acknowledge(p); }
                        else if (p.getPurchaseState() == Purchase.PurchaseState.PENDING) waiting = true;
                    }
                    pending = waiting && !has;
                    prefs.edit().putBoolean("owned", has).apply();
                    changed.run();
                });
    }

    /** BUY: opens Google Play's payment sheet. False when there's nothing to buy yet. */
    boolean buy() {
        ProductDetails d = details;
        if (client == null || !client.isReady() || d == null) {
            activity.runOnUiThread(this::connect);  // ask Google Play again, so the next tap can work
            return false;
        }
        BillingFlowParams params = BillingFlowParams.newBuilder()
                .setProductDetailsParamsList(Collections.singletonList(
                        BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(d).build()))
                .build();
        activity.runOnUiThread(() -> client.launchBillingFlow(activity, params));
        return true;
    }

    @Override
    public void onPurchasesUpdated(BillingResult r, List<Purchase> purchases) {
        int code = r.getResponseCode();
        if (code == BillingClient.BillingResponseCode.OK && purchases != null) {
            for (Purchase p : purchases) {
                if (!p.getProducts().contains(PRODUCT)) continue;
                if (p.getPurchaseState() == Purchase.PurchaseState.PURCHASED) {
                    pending = false;
                    prefs.edit().putBoolean("owned", true).apply();
                    acknowledge(p);
                } else if (p.getPurchaseState() == Purchase.PurchaseState.PENDING) {
                    pending = true;
                }
            }
        } else if (code == BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED) {
            refresh();
        }
        changed.run();
    }

    /** Google refunds a purchase that isn't acknowledged within 3 days. */
    private void acknowledge(Purchase p) {
        if (p.isAcknowledged()) return;
        client.acknowledgePurchase(AcknowledgePurchaseParams.newBuilder().setPurchaseToken(p.getPurchaseToken()).build(),
                (r) -> { if (r.getResponseCode() != BillingClient.BillingResponseCode.OK) Log.w(TAG, "acknowledge failed: " + r.getDebugMessage()); });
    }

    /** Test builds only: pretend to own premium, be a founder, or neither. */
    void debugSet(String mode) {
        prefs.edit().putBoolean("testOwned", "owned".equals(mode)).putBoolean("testFounder", "founder".equals(mode)).apply();
        changed.run();
    }
}
