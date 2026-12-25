package com.opennutritracker.ont.opennutritracker

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import android.webkit.CookieManager
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/**
 * Stores the YouTube Music session cookie encrypted with an AndroidKeyStore
 * AES-256-GCM key, migrating any legacy plaintext cookie from `aeri_prefs`
 * once and removing the plaintext entry.
 */
class AeriCookieStore(context: Context) {
    private val app = context.applicationContext
    private val securePrefs = app.getSharedPreferences(SECURE_PREFS, Context.MODE_PRIVATE)
    private val legacyPrefs = app.getSharedPreferences(LEGACY_PREFS, Context.MODE_PRIVATE)

    fun readCookie(): String? {
        val encrypted = securePrefs.getString(KEY_COOKIE, null)
        if (!encrypted.isNullOrEmpty()) {
            return runCatching { decrypt(encrypted) }.getOrNull()
        }
        val legacy = legacyPrefs.getString(LEGACY_KEY_COOKIE, null)?.trim()
        if (!legacy.isNullOrEmpty()) {
            writeCookie(legacy)
            legacyPrefs.edit().remove(LEGACY_KEY_COOKIE).apply()
            return legacy
        }
        return null
    }

    fun writeCookie(cookie: String) {
        val trimmed = cookie.trim()
        if (trimmed.isEmpty()) {
            securePrefs.edit().remove(KEY_COOKIE).apply()
            legacyPrefs.edit().remove(LEGACY_KEY_COOKIE).apply()
            return
        }
        val encrypted = encrypt(trimmed)
        securePrefs.edit().putString(KEY_COOKIE, encrypted).apply()
        legacyPrefs.edit().remove(LEGACY_KEY_COOKIE).apply()
    }

    fun clearSession() {
        writeCookie("")
        expireYouTubeAuthCookies(CookieManager.getInstance())
    }

    private fun expireYouTubeAuthCookies(manager: CookieManager) {
        val domains = listOf(
            "https://music.youtube.com",
            "https://.youtube.com",
            "https://accounts.google.com",
            "https://.google.com",
        )
        val authCookies = listOf(
            "SAPISID",
            "__Secure-3PAPISID",
            "__Secure-1PAPISID",
            "SID",
            "HSID",
            "SSID",
            "APISID",
            "LOGIN_INFO",
            "__Secure-3PSID",
            "__Secure-1PSID",
        )
        for (domain in domains) {
            for (name in authCookies) {
                manager.setCookie(domain, "$name=; Max-Age=0; Path=/; Secure")
            }
        }
        manager.flush()
    }

    private fun getOrCreateKey(): SecretKey {
        val keyStore = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
        val existing = keyStore.getKey(KEY_ALIAS, null) as? SecretKey
        if (existing != null) return existing

        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, ANDROID_KEYSTORE)
        generator.init(
            KeyGenParameterSpec.Builder(
                KEY_ALIAS,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
            )
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .build(),
        )
        return generator.generateKey()
    }

    private fun encrypt(plaintext: String): String {
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.ENCRYPT_MODE, getOrCreateKey())
        val iv = cipher.iv
        val ciphertext = cipher.doFinal(plaintext.toByteArray(Charsets.UTF_8))
        val combined = ByteArray(1 + iv.size + ciphertext.size)
        combined[0] = iv.size.toByte()
        System.arraycopy(iv, 0, combined, 1, iv.size)
        System.arraycopy(ciphertext, 0, combined, 1 + iv.size, ciphertext.size)
        return Base64.encodeToString(combined, Base64.NO_WRAP)
    }

    private fun decrypt(encoded: String): String {
        val combined = Base64.decode(encoded, Base64.NO_WRAP)
        val ivLen = combined[0].toInt() and 0xFF
        val iv = combined.copyOfRange(1, 1 + ivLen)
        val ciphertext = combined.copyOfRange(1 + ivLen, combined.size)
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.DECRYPT_MODE, getOrCreateKey(), GCMParameterSpec(128, iv))
        return String(cipher.doFinal(ciphertext), Charsets.UTF_8)
    }

    companion object {
        private const val ANDROID_KEYSTORE = "AndroidKeyStore"
        private const val KEY_ALIAS = "physiqueos_aeri_cookie_key"
        private const val TRANSFORMATION = "AES/GCM/NoPadding"
        private const val SECURE_PREFS = "aeri_secure_prefs"
        private const val KEY_COOKIE = "ytm_cookie_enc"
        private const val LEGACY_PREFS = "aeri_prefs"
        private const val LEGACY_KEY_COOKIE = "ytm_cookie"
    }
}
