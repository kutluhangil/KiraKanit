package dev.kutluhangil.kirakanit.data

import android.app.Activity
import android.content.Context
import androidx.core.content.edit
import com.android.billingclient.api.AcknowledgePurchaseParams
import com.android.billingclient.api.BillingClient
import com.android.billingclient.api.BillingClient.BillingResponseCode
import com.android.billingclient.api.BillingClientStateListener
import com.android.billingclient.api.BillingFlowParams
import com.android.billingclient.api.BillingResult
import com.android.billingclient.api.PendingPurchasesParams
import com.android.billingclient.api.ProductDetails
import com.android.billingclient.api.Purchase
import com.android.billingclient.api.PurchasesUpdatedListener
import com.android.billingclient.api.QueryProductDetailsParams
import com.android.billingclient.api.QueryPurchasesParams
import dev.kutluhangil.kirakanit.R
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/** The one-time report pack, bought and restored through Google Play. */
class PlayBillingManager(context: Context) : PurchasesUpdatedListener {
    private val prefs = context.getSharedPreferences("kirakanit_billing", Context.MODE_PRIVATE)

    private val _entitlement = MutableStateFlow(EntitlementState(prefs.getBoolean("unlocked_report_pack", false)))
    val entitlement: StateFlow<EntitlementState> = _entitlement.asStateFlow()

    private val _product = MutableStateFlow<ProductDetails?>(null)
    val product: StateFlow<ProductDetails?> = _product.asStateFlow()

    private val _isLoading = MutableStateFlow(false)
    val isLoading: StateFlow<Boolean> = _isLoading.asStateFlow()

    private val _message = MutableStateFlow<UiText?>(null)
    val message: StateFlow<UiText?> = _message.asStateFlow()

    private val client: BillingClient = BillingClient.newBuilder(context)
        .setListener(this)
        .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
        .enableAutoServiceReconnection()
        .build()

    /** Quietly loads the price and what this account already owns. */
    fun refresh() = connected { ready ->
        if (ready) {
            queryProduct()
            queryPurchases(tellsResult = false)
        }
    }

    /** The person asked for it, so the outcome is always said. */
    fun restore() {
        _message.value = null
        connected { ready ->
            if (ready) queryPurchases(tellsResult = true) else _message.value = UiText(R.string.purchase_restore_failed)
        }
    }

    private fun connected(block: (Boolean) -> Unit) {
        if (client.isReady) {
            block(true)
            return
        }
        _isLoading.value = true
        client.startConnection(object : BillingClientStateListener {
            override fun onBillingSetupFinished(result: BillingResult) {
                _isLoading.value = false
                block(result.responseCode == BillingResponseCode.OK)
            }

            override fun onBillingServiceDisconnected() {
                _isLoading.value = false
            }
        })
    }

    private fun queryProduct() {
        _isLoading.value = true
        val pack = QueryProductDetailsParams.Product.newBuilder()
            .setProductId(KiraKanitProducts.REPORT_PACK)
            .setProductType(BillingClient.ProductType.INAPP)
            .build()
        val params = QueryProductDetailsParams.newBuilder().setProductList(listOf(pack)).build()
        client.queryProductDetailsAsync(params) { result, details ->
            _isLoading.value = false
            if (result.responseCode == BillingResponseCode.OK) _product.value = details.productDetailsList.firstOrNull()
        }
    }

    private fun queryPurchases(tellsResult: Boolean) {
        val params = QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.INAPP).build()
        client.queryPurchasesAsync(params) { result, purchases ->
            if (result.responseCode != BillingResponseCode.OK) {
                if (tellsResult) _message.value = UiText(R.string.purchase_restore_failed)
                return@queryPurchasesAsync
            }
            val pack = purchases.firstOrNull {
                it.purchaseState == Purchase.PurchaseState.PURCHASED && KiraKanitProducts.REPORT_PACK in it.products
            }
            if (pack == null) {
                setUnlocked(false)
                if (tellsResult) _message.value = UiText(R.string.purchase_none_found)
            } else {
                grant(pack, if (tellsResult) UiText(R.string.purchase_restored) else null)
            }
        }
    }

    fun buy(activity: Activity) {
        val details = _product.value ?: return
        _message.value = null
        val item = BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(details).build()
        client.launchBillingFlow(activity, BillingFlowParams.newBuilder().setProductDetailsParamsList(listOf(item)).build())
    }

    override fun onPurchasesUpdated(result: BillingResult, purchases: MutableList<Purchase>?) {
        when (result.responseCode) {
            BillingResponseCode.OK -> purchases.orEmpty().filter { KiraKanitProducts.REPORT_PACK in it.products }.forEach {
                if (it.purchaseState == Purchase.PurchaseState.PENDING) {
                    _message.value = UiText(R.string.purchase_pending)
                } else {
                    grant(it, UiText(R.string.purchase_done))
                }
            }
            BillingResponseCode.USER_CANCELED -> Unit
            BillingResponseCode.ITEM_ALREADY_OWNED -> restore()
            else -> _message.value = UiText(R.string.purchase_failed)
        }
    }

    /** Google refunds a purchase that is not acknowledged within three days, so every refresh tries again. */
    private fun grant(purchase: Purchase, success: UiText?) {
        setUnlocked(true)
        if (success != null) _message.value = success
        if (purchase.isAcknowledged) return
        val params = AcknowledgePurchaseParams.newBuilder().setPurchaseToken(purchase.purchaseToken).build()
        client.acknowledgePurchase(params) {}
    }

    private fun setUnlocked(unlocked: Boolean) {
        prefs.edit { putBoolean("unlocked_report_pack", unlocked) }
        _entitlement.value = EntitlementState(unlocked)
    }
}
