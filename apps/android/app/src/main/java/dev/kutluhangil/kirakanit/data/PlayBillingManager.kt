package dev.kutluhangil.kirakanit.data

import android.app.Activity
import android.content.Context
import com.android.billingclient.api.AcknowledgePurchaseParams
import com.android.billingclient.api.BillingClient
import com.android.billingclient.api.BillingClientStateListener
import com.android.billingclient.api.BillingFlowParams
import com.android.billingclient.api.BillingResult
import com.android.billingclient.api.ProductDetails
import com.android.billingclient.api.Purchase
import com.android.billingclient.api.PurchasesUpdatedListener
import com.android.billingclient.api.QueryProductDetailsParams
import com.android.billingclient.api.QueryPurchasesParams
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

class PlayBillingManager(context: Context) : PurchasesUpdatedListener {
    private val _entitlement = MutableStateFlow(EntitlementState())
    val entitlement: StateFlow<EntitlementState> = _entitlement.asStateFlow()

    private val _products = MutableStateFlow<List<ProductDetails>>(emptyList())
    val products: StateFlow<List<ProductDetails>> = _products.asStateFlow()

    private val _statusMessage = MutableStateFlow<String?>(null)
    val statusMessage: StateFlow<String?> = _statusMessage.asStateFlow()

    private val billingClient: BillingClient = BillingClient.newBuilder(context.applicationContext)
        .setListener(this)
        .enablePendingPurchases()
        .build()

    fun connectAndRefresh() {
        if (billingClient.isReady) {
            queryProducts()
            restorePurchases()
            return
        }
        billingClient.startConnection(object : BillingClientStateListener {
            override fun onBillingSetupFinished(result: BillingResult) {
                if (result.responseCode == BillingClient.BillingResponseCode.OK) {
                    queryProducts()
                    restorePurchases()
                } else {
                    _statusMessage.value = "Google Play bağlantısı hazır değil (kod: ${result.responseCode})."
                }
            }

            override fun onBillingServiceDisconnected() {
                _statusMessage.value = "Google Play bağlantısı kesildi."
            }
        })
    }

    private fun queryProducts() {
        val inAppParams = QueryProductDetailsParams.newBuilder()
            .setProductList(
                listOf(
                    QueryProductDetailsParams.Product.newBuilder()
                        .setProductId(KiraKanitProducts.REPORT_PACK)
                        .setProductType(BillingClient.ProductType.INAPP)
                        .build()
                )
            )
            .build()

        billingClient.queryProductDetailsAsync(inAppParams) { res, detailsList ->
            if (res.responseCode == BillingClient.BillingResponseCode.OK && detailsList.isNotEmpty()) {
                _products.value = detailsList
            }
        }
    }

    fun launchPurchase(activity: Activity, productDetails: ProductDetails) {
        val params = BillingFlowParams.newBuilder()
            .setProductDetailsParamsList(
                listOf(
                    BillingFlowParams.ProductDetailsParams.newBuilder()
                        .setProductDetails(productDetails)
                        .build()
                )
            )
            .build()
        billingClient.launchBillingFlow(activity, params)
    }

    fun restorePurchases() {
        if (!billingClient.isReady) {
            connectAndRefresh()
            return
        }
        val params = QueryPurchasesParams.newBuilder()
            .setProductType(BillingClient.ProductType.INAPP)
            .build()
        billingClient.queryPurchasesAsync(params) { res, purchases ->
            if (res.responseCode == BillingClient.BillingResponseCode.OK) {
                purchases.forEach { applyPurchase(it) }
                _statusMessage.value = "Satın alımlar kontrol edildi."
            }
        }
    }

    override fun onPurchasesUpdated(result: BillingResult, purchases: MutableList<Purchase>?) {
        when (result.responseCode) {
            BillingClient.BillingResponseCode.OK -> {
                purchases?.forEach { applyPurchase(it) }
                _statusMessage.value = "Satın alma tamamlandı."
            }
            BillingClient.BillingResponseCode.USER_CANCELED -> {
                _statusMessage.value = "Satın alma iptal edildi."
            }
            else -> {
                _statusMessage.value = "Satın alma tamamlanamadı (kod: ${result.responseCode})."
            }
        }
    }

    private fun applyPurchase(purchase: Purchase) {
        if (purchase.purchaseState != Purchase.PurchaseState.PURCHASED) return
        if (!purchase.isAcknowledged) {
            val ack = AcknowledgePurchaseParams.newBuilder()
                .setPurchaseToken(purchase.purchaseToken)
                .build()
            billingClient.acknowledgePurchase(ack) {}
        }
        val current = _entitlement.value
        _entitlement.value = current.copy(
            unlockedReportPack = current.unlockedReportPack || purchase.products.contains(KiraKanitProducts.REPORT_PACK),
            activeAgentSubscription = current.activeAgentSubscription || purchase.products.contains(KiraKanitProducts.AGENT_MONTHLY)
        )
    }

    fun endConnection() {
        if (billingClient.isReady) billingClient.endConnection()
    }
}
