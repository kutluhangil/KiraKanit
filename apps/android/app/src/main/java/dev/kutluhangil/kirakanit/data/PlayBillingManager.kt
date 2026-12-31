package dev.kutluhangil.kirakanit.data

import android.app.Activity
import android.content.Context
import com.android.billingclient.api.AcknowledgePurchaseParams
import com.android.billingclient.api.BillingClient
import com.android.billingclient.api.BillingClientStateListener
import com.android.billingclient.api.BillingFlowParams
import com.android.billingclient.api.BillingResult
import com.android.billingclient.api.PendingPurchasesParams
import com.android.billingclient.api.ProductDetails
import com.android.billingclient.api.Purchase
import com.android.billingclient.api.PurchasesUpdatedListener
import com.android.billingclient.api.QueryProductDetailsParams
import com.android.billingclient.api.QueryPurchasesParams
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

class PlayBillingManager(context: Context) : PurchasesUpdatedListener {
    private val prefs = context.applicationContext.getSharedPreferences("kirakanit_billing", Context.MODE_PRIVATE)
    private var reconnectAttempts = 0

    private val _entitlement = MutableStateFlow(
        EntitlementState(
            unlockedReportPack = prefs.getBoolean("unlocked_report_pack", false),
            activeAgentSubscription = false
        )
    )
    val entitlement: StateFlow<EntitlementState> = _entitlement.asStateFlow()

    private val _products = MutableStateFlow<List<ProductDetails>>(emptyList())
    val products: StateFlow<List<ProductDetails>> = _products.asStateFlow()

    private val _statusMessage = MutableStateFlow<String?>(null)
    val statusMessage: StateFlow<String?> = _statusMessage.asStateFlow()

    private val billingClient: BillingClient = BillingClient.newBuilder(context.applicationContext)
        .setListener(this)
        .enablePendingPurchases(
            PendingPurchasesParams.newBuilder()
                .enableOneTimeProducts()
                .build()
        )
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
                    reconnectAttempts = 0
                    queryProducts()
                    restorePurchases()
                } else {
                    _statusMessage.value = "Google Play bağlantısı hazır değil (kod: ${result.responseCode})."
                }
            }

            override fun onBillingServiceDisconnected() {
                if (reconnectAttempts < 3) {
                    reconnectAttempts += 1
                    connectAndRefresh()
                } else {
                    _statusMessage.value = "Google Play bağlantısı kesildi."
                }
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
                val activePurchases = purchases.filter { it.purchaseState == Purchase.PurchaseState.PURCHASED }
                val hasPack = activePurchases.any { it.products.contains(KiraKanitProducts.REPORT_PACK) }
                if (!hasPack) {
                    updateReportPackEntitlement(false)
                    _statusMessage.value = "Aktif satın alım bulunamadı."
                } else {
                    activePurchases.forEach { acknowledgeAndGrant(it) }
                    _statusMessage.value = "Satın alımlarınız doğrulandı."
                }
            }
        }
    }

    override fun onPurchasesUpdated(result: BillingResult, purchases: MutableList<Purchase>?) {
        when (result.responseCode) {
            BillingClient.BillingResponseCode.OK -> {
                purchases?.forEach { purchase ->
                    when (purchase.purchaseState) {
                        Purchase.PurchaseState.PURCHASED -> acknowledgeAndGrant(purchase)
                        Purchase.PurchaseState.PENDING -> {
                            _statusMessage.value = "Ödemeniz onay bekliyor; onaylandığında özellikler otomatik açılır."
                        }
                        else -> Unit
                    }
                }
            }
            BillingClient.BillingResponseCode.USER_CANCELED -> {
                _statusMessage.value = "Satın alma iptal edildi."
            }
            else -> {
                _statusMessage.value = "Satın alma tamamlanamadı (kod: ${result.responseCode})."
            }
        }
    }

    private fun acknowledgeAndGrant(purchase: Purchase) {
        if (!purchase.products.contains(KiraKanitProducts.REPORT_PACK)) return
        if (purchase.isAcknowledged) {
            updateReportPackEntitlement(true)
            _statusMessage.value = "Satın alma tamamlandı; tüm özellikler açıldı."
            return
        }
        val ack = AcknowledgePurchaseParams.newBuilder()
            .setPurchaseToken(purchase.purchaseToken)
            .build()
        billingClient.acknowledgePurchase(ack) { ackResult ->
            if (ackResult.responseCode == BillingClient.BillingResponseCode.OK) {
                updateReportPackEntitlement(true)
                _statusMessage.value = "Satın alma tamamlandı; tüm özellikler açıldı."
            } else {
                _statusMessage.value = "Satın alma onayı sunucuya iletilemedi (kod: ${ackResult.responseCode}); lütfen tekrar deneyin."
            }
        }
    }

    private fun updateReportPackEntitlement(unlocked: Boolean) {
        prefs.edit().putBoolean("unlocked_report_pack", unlocked).apply()
        _entitlement.value = _entitlement.value.copy(unlockedReportPack = unlocked)
    }

    fun endConnection() {
        if (billingClient.isReady) billingClient.endConnection()
    }
}
