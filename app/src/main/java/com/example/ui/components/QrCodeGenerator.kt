package com.example.ui.components

import android.graphics.Bitmap
import android.graphics.Color
import kotlin.math.abs

/**
 * Pure-Kotlin ISO/IEC 18004 QR Code generator (Byte mode, ECC Level L, Versions 1..8)
 * producing high-contrast QR bitmaps from server-issued `qr_token` strings without
 * external runtime dependencies.
 */
object QrCodeGenerator {

    private data class VersionSpec(
        val version: Int,
        val size: Int,
        val dataCodewords: Int,
        val ecCodewordsPerBlock: Int,
        val numBlocks: Int,
        val remainderBits: Int,
        val alignmentCenters: IntArray,
    )

    // ISO/IEC 18004 ECC Level L specs for Versions 1..8 (single group, equal blocks)
    private val VERSION_SPECS = listOf(
        VersionSpec(1, 21, 19, 7, 1, 0, intArrayOf()),
        VersionSpec(2, 25, 34, 10, 1, 7, intArrayOf(6, 18)),
        VersionSpec(3, 29, 55, 15, 1, 7, intArrayOf(6, 22)),
        VersionSpec(4, 33, 80, 20, 1, 7, intArrayOf(6, 26)),
        VersionSpec(5, 37, 108, 26, 1, 7, intArrayOf(6, 30)),
        VersionSpec(6, 41, 136, 18, 2, 7, intArrayOf(6, 34)),
        VersionSpec(7, 45, 156, 20, 2, 0, intArrayOf(6, 22, 38)),
        VersionSpec(8, 49, 194, 24, 2, 0, intArrayOf(6, 24, 42)),
    )

    fun encodeToMatrix(content: String): Array<BooleanArray>? {
        if (content.isBlank()) return null
        val payload = content.toByteArray(Charsets.UTF_8)
        // Byte mode header: 4-bit mode (0100) + 8-bit character count (Versions 1..8)
        val spec = VERSION_SPECS.firstOrNull { spec ->
            val maxBytes = (spec.dataCodewords * 8 - 12) / 8
            payload.size <= maxBytes
        } ?: return null

        val dataCodewords = buildDataCodewords(payload, spec.dataCodewords)
        val finalBits = interleaveAndAppendEc(dataCodewords, spec)

        val size = spec.size
        val modules = Array(size) { BooleanArray(size) }
        val isFunction = Array(size) { BooleanArray(size) }

        placeFunctionPatterns(modules, isFunction, spec)
        placeDataBits(modules, isFunction, finalBits, size)

        var bestMask = 0
        var bestPenalty = Int.MAX_VALUE
        for (mask in 0..7) {
            val candidate = Array(size) { r -> modules[r].copyOf() }
            applyMask(candidate, isFunction, mask, size)
            placeFormatInfo(candidate, isFunction, mask, size)
            val penalty = calculatePenalty(candidate, size)
            if (penalty < bestPenalty) {
                bestPenalty = penalty
                bestMask = mask
            }
        }

        applyMask(modules, isFunction, bestMask, size)
        placeFormatInfo(modules, isFunction, bestMask, size)
        return modules
    }

    fun generateBitmap(
        content: String,
        sizePx: Int = 512,
        quietZoneModules: Int = 4,
        darkColor: Int = Color.rgb(17, 24, 26),
        lightColor: Int = Color.WHITE,
    ): Bitmap? {
        val matrix = encodeToMatrix(content) ?: return null
        val matrixSize = matrix.size
        val totalModules = matrixSize + quietZoneModules * 2
        val scale = (sizePx / totalModules).coerceAtLeast(1)
        val bitmapSize = totalModules * scale
        val pixels = IntArray(bitmapSize * bitmapSize) { lightColor }

        for (my in 0 until matrixSize) {
            for (mx in 0 until matrixSize) {
                if (matrix[my][mx]) {
                    val startX = (mx + quietZoneModules) * scale
                    val startY = (my + quietZoneModules) * scale
                    for (dy in 0 until scale) {
                        val rowOffset = (startY + dy) * bitmapSize + startX
                        for (dx in 0 until scale) {
                            pixels[rowOffset + dx] = darkColor
                        }
                    }
                }
            }
        }

        return Bitmap.createBitmap(bitmapSize, bitmapSize, Bitmap.Config.ARGB_8888).apply {
            setPixels(pixels, 0, bitmapSize, 0, 0, bitmapSize, bitmapSize)
        }
    }

    private fun buildDataCodewords(payload: ByteArray, capacityBytes: Int): IntArray {
        val bits = ArrayList<Int>(capacityBytes * 8)
        fun appendBits(value: Int, count: Int) {
            for (i in (count - 1) downTo 0) {
                bits.add((value ushr i) and 1)
            }
        }

        // Byte mode indicator: 0100
        appendBits(0b0100, 4)
        // Character count indicator (8 bits for versions 1..9)
        appendBits(payload.size, 8)
        for (b in payload) {
            appendBits(b.toInt() and 0xFF, 8)
        }

        val capacityBits = capacityBytes * 8
        val terminatorBits = (capacityBits - bits.size).coerceAtMost(4)
        repeat(terminatorBits) { bits.add(0) }
        while (bits.size % 8 != 0) {
            bits.add(0)
        }

        val padBytes = intArrayOf(0xEC, 0x11)
        var padIdx = 0
        while (bits.size < capacityBits) {
            appendBits(padBytes[padIdx % 2], 8)
            padIdx++
        }

        return IntArray(capacityBytes) { idx ->
            var v = 0
            for (b in 0 until 8) {
                v = (v shl 1) or bits[idx * 8 + b]
            }
            v
        }
    }

    private fun interleaveAndAppendEc(data: IntArray, spec: VersionSpec): List<Int> {
        val blocks = spec.numBlocks
        val blockSize = data.size / blocks
        val ecLen = spec.ecCodewordsPerBlock
        val genPoly = rsGeneratorPoly(ecLen)

        val dataBlocks = Array(blocks) { b ->
            data.copyOfRange(b * blockSize, (b + 1) * blockSize)
        }
        val ecBlocks = Array(blocks) { b ->
            rsComputeRemainder(dataBlocks[b], genPoly)
        }

        val stream = ArrayList<Int>(data.size + blocks * ecLen)
        for (i in 0 until blockSize) {
            for (b in 0 until blocks) {
                stream.add(dataBlocks[b][i])
            }
        }
        for (i in 0 until ecLen) {
            for (b in 0 until blocks) {
                stream.add(ecBlocks[b][i])
            }
        }

        val bits = ArrayList<Int>(stream.size * 8 + spec.remainderBits)
        for (cw in stream) {
            for (bit in 7 downTo 0) {
                bits.add((cw ushr bit) and 1)
            }
        }
        repeat(spec.remainderBits) { bits.add(0) }
        return bits
    }

    private fun placeFunctionPatterns(
        modules: Array<BooleanArray>,
        isFunction: Array<BooleanArray>,
        spec: VersionSpec,
    ) {
        val size = spec.size
        fun setFn(r: Int, c: Int, value: Boolean) {
            if (r in 0 until size && c in 0 until size) {
                modules[r][c] = value
                isFunction[r][c] = true
            }
        }

        fun placeFinder(top: Int, left: Int) {
            for (dr in -1..7) {
                for (dc in -1..7) {
                    val r = top + dr
                    val c = left + dc
                    if (r !in 0 until size || c !in 0 until size) continue
                    val dark = dr in 0..6 && dc in 0..6 && (
                        dr == 0 || dr == 6 || dc == 0 || dc == 6 ||
                            (dr in 2..4 && dc in 2..4)
                        )
                    setFn(r, c, dark)
                }
            }
        }

        placeFinder(0, 0)
        placeFinder(0, size - 7)
        placeFinder(size - 7, 0)

        // Alignment patterns
        val centers = spec.alignmentCenters
        for (cy in centers) {
            for (cx in centers) {
                if (isFunction[cy][cx]) continue
                for (dr in -2..2) {
                    for (dc in -2..2) {
                        val dark = abs(dr) == 2 || abs(dc) == 2 || (dr == 0 && dc == 0)
                        setFn(cy + dr, cx + dc, dark)
                    }
                }
            }
        }

        // Timing patterns
        for (i in 8 until size - 8) {
            val dark = i % 2 == 0
            if (!isFunction[6][i]) setFn(6, i, dark)
            if (!isFunction[i][6]) setFn(i, 6, dark)
        }

        // Dark module
        setFn(size - 8, 8, true)

        // Reserve format info cells
        for (i in 0..8) {
            if (i != 6) {
                isFunction[8][i] = true
                isFunction[i][8] = true
            }
        }
        for (i in 0..7) {
            isFunction[8][size - 1 - i] = true
            if (i < 7) isFunction[size - 1 - i][8] = true
        }

        // Version info (Versions 7+)
        if (spec.version >= 7) {
            val bits = bchVersionInfo(spec.version)
            for (i in 0 until 18) {
                val bit = ((bits ushr i) and 1) == 1
                val r = i / 3
                val c = size - 11 + (i % 3)
                setFn(r, c, bit)
                setFn(c, r, bit)
            }
        }
    }

    private fun placeDataBits(
        modules: Array<BooleanArray>,
        isFunction: Array<BooleanArray>,
        bits: List<Int>,
        size: Int,
    ) {
        var bitIdx = 0
        var upward = true
        var col = size - 1
        while (col > 0) {
            if (col == 6) col--
            for (step in 0 until size) {
                val r = if (upward) size - 1 - step else step
                for (dc in 0..1) {
                    val c = col - dc
                    if (!isFunction[r][c]) {
                        modules[r][c] = if (bitIdx < bits.size) bits[bitIdx++] == 1 else false
                    }
                }
            }
            upward = !upward
            col -= 2
        }
    }

    private fun applyMask(
        modules: Array<BooleanArray>,
        isFunction: Array<BooleanArray>,
        mask: Int,
        size: Int,
    ) {
        for (r in 0 until size) {
            for (c in 0 until size) {
                if (isFunction[r][c]) continue
                val invert = when (mask) {
                    0 -> (r + c) % 2 == 0
                    1 -> r % 2 == 0
                    2 -> c % 3 == 0
                    3 -> (r + c) % 3 == 0
                    4 -> ((r / 2) + (c / 3)) % 2 == 0
                    5 -> (r * c) % 2 + (r * c) % 3 == 0
                    6 -> (((r * c) % 2) + ((r * c) % 3)) % 2 == 0
                    7 -> (((r + c) % 2) + ((r * c) % 3)) % 2 == 0
                    else -> false
                }
                if (invert) modules[r][c] = !modules[r][c]
            }
        }
    }

    private fun placeFormatInfo(
        modules: Array<BooleanArray>,
        isFunction: Array<BooleanArray>,
        mask: Int,
        size: Int,
    ) {
        // ECC Level L = 01
        val data = (0b01 shl 3) or mask
        var rem = data
        repeat(10) {
            rem = (rem shl 1) xor (((rem ushr 9) and 1) * 0x537)
        }
        val bits = ((data shl 10) or rem) xor 0x5412

        for (i in 0..5) modules[8][i] = ((bits ushr i) and 1) == 1
        modules[8][7] = ((bits ushr 6) and 1) == 1
        modules[8][8] = ((bits ushr 7) and 1) == 1
        modules[7][8] = ((bits ushr 8) and 1) == 1
        for (i in 9..14) modules[14 - i][8] = ((bits ushr i) and 1) == 1

        for (i in 0..7) modules[size - 1 - i][8] = ((bits ushr i) and 1) == 1
        for (i in 8..14) modules[8][size - 15 + i] = ((bits ushr i) and 1) == 1
        modules[size - 8][8] = true
    }

    private fun bchVersionInfo(version: Int): Int {
        var rem = version
        repeat(12) {
            rem = (rem shl 1) xor (((rem ushr 11) and 1) * 0x1F25)
        }
        return (version shl 12) or rem
    }

    private fun calculatePenalty(modules: Array<BooleanArray>, size: Int): Int {
        var penalty = 0
        // Rule 1: 5+ consecutive same color in row/col
        for (r in 0 until size) {
            var runLen = 1
            for (c in 1 until size) {
                if (modules[r][c] == modules[r][c - 1]) {
                    runLen++
                } else {
                    if (runLen >= 5) penalty += 3 + (runLen - 5)
                    runLen = 1
                }
            }
            if (runLen >= 5) penalty += 3 + (runLen - 5)
        }
        for (c in 0 until size) {
            var runLen = 1
            for (r in 1 until size) {
                if (modules[r][c] == modules[r - 1][c]) {
                    runLen++
                } else {
                    if (runLen >= 5) penalty += 3 + (runLen - 5)
                    runLen = 1
                }
            }
            if (runLen >= 5) penalty += 3 + (runLen - 5)
        }
        // Rule 2: 2x2 blocks
        for (r in 0 until size - 1) {
            for (c in 0 until size - 1) {
                val color = modules[r][c]
                if (modules[r][c + 1] == color && modules[r + 1][c] == color && modules[r + 1][c + 1] == color) {
                    penalty += 3
                }
            }
        }
        return penalty
    }

    // GF(256) with primitive polynomial 0x11D
    private fun gfMultiply(x: Int, y: Int): Int {
        var a = x
        var b = y
        var z = 0
        for (i in 0 until 8) {
            if ((b and 1) != 0) z = z xor a
            val highBit = a and 0x80
            a = (a shl 1) and 0xFF
            if (highBit != 0) a = a xor 0x1D
            b = b ushr 1
        }
        return z
    }

    private fun rsGeneratorPoly(degree: Int): IntArray {
        var result = IntArray(degree)
        result[degree - 1] = 1
        var root = 1
        for (i in 0 until degree) {
            for (j in 0 until degree) {
                result[j] = gfMultiply(result[j], root)
                if (j + 1 < degree) {
                    result[j] = result[j] xor result[j + 1]
                }
            }
            root = gfMultiply(root, 0x02)
        }
        return result
    }

    private fun rsComputeRemainder(data: IntArray, divisor: IntArray): IntArray {
        val result = IntArray(divisor.size)
        for (b in data) {
            val factor = b xor result[0]
            System.arraycopy(result, 1, result, 0, result.size - 1)
            result[result.size - 1] = 0
            for (i in divisor.indices) {
                result[i] = result[i] xor gfMultiply(divisor[i], factor)
            }
        }
        return result
    }
}
