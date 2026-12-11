package com.vscodroid.setup

import android.content.Context
import android.system.Os
import java.io.File
import java.io.FileInputStream
import java.security.MessageDigest
import java.util.zip.ZipInputStream

object BootstrapInstaller {

    private const val BOOTSTRAP_ASSET = "bootstrap-aarch64.zip"
    private const val MARKER_NAME = "bootstrap.sha256"

    fun prefixDir(context: Context): File = File(context.filesDir, "usr")

    fun isInstalled(context: Context): Boolean {
        val prefix = prefixDir(context)
        return File(prefix, "bin/bash").exists() && File(prefix, MARKER_NAME).exists()
    }

    fun installIfNeeded(context: Context): Boolean {
        if (isInstalled(context)) return true
        val staging = File(context.filesDir, "usr-staging")
        return try {
            installInternal(context, staging)
        } catch (e: Exception) {
            staging.deleteRecursively()
            com.vscodroid.util.Logger.w("BootstrapInstaller", "Bootstrap install failed: ${e.message}")
            false
        }
    }

    private fun installInternal(context: Context, staging: File): Boolean {
        staging.deleteRecursively()
        staging.mkdirs()
        val expectedSha = readExpectedSha(context) ?: return false
        val zipBytes = context.assets.open(BOOTSTRAP_ASSET).readBytes()
        if (sha256Hex(zipBytes) != expectedSha) return false
        val symlinks = mutableListOf<Pair<String, File>>()
        ZipInputStream(zipBytes.inputStream()).use { zip ->
            var entry = zip.nextEntry
            while (entry != null) {
                val target = File(staging, entry.name)
                if (entry.name == "SYMLINKS.txt") {
                    val text = zip.readBytes().decodeToString()
                    for (line in text.lineSequence()) {
                        val parts = line.split("←")
                        if (parts.size == 2) symlinks.add(parts[0] to File(staging, parts[1]))
                    }
                } else if (entry.isDirectory) {
                    target.mkdirs()
                } else {
                    target.parentFile?.mkdirs()
                    target.outputStream().use { out -> zip.copyTo(out) }
                    if (entry.name.startsWith("bin/") || entry.name.startsWith("libexec")) {
                        runCatching { Os.chmod(target.absolutePath, 448) }
                    }
                }
                zip.closeEntry()
                entry = zip.nextEntry
            }
        }
        if (symlinks.isEmpty()) {
            staging.deleteRecursively()
            return false
        }
        for ((source, dest) in symlinks) {
            dest.parentFile?.mkdirs()
            runCatching { Os.symlink(source, dest.absolutePath) }
        }
        File(staging, MARKER_NAME).writeText(expectedSha)
        val prefix = prefixDir(context)
        prefix.deleteRecursively()
        if (!staging.renameTo(prefix)) {
            staging.deleteRecursively()
            return false
        }
        return true
    }

    private fun readExpectedSha(context: Context): String? = runCatching {
        context.assets.open("bootstrap.marker").bufferedReader().use { it.readText() }
            .trim().split(" ").firstOrNull()
    }.getOrNull()

    private fun sha256Hex(bytes: ByteArray): String {
        val digest = MessageDigest.getInstance("SHA-256").digest(bytes)
        return digest.joinToString("") { "%02x".format(it) }
    }

    fun sha256OfFile(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        FileInputStream(file).use { input ->
            val buffer = ByteArray(8192)
            while (true) {
                val read = input.read(buffer)
                if (read < 0) break
                digest.update(buffer, 0, read)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }
}
