package com.example

import com.example.data.remote.dto.CustomerExtensionParser
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class VisualBuilderLayoutTest {

    @Test
    fun `parseSyncBundle parses published visual builder layouts ordered and filtered`() {
        val json = """
            {
              "success": true,
              "data": {
                "config_revision": 45,
                "layouts": [
                  {
                    "id": 9,
                    "screen_key": "home",
                    "version_number": 3,
                    "min_app_version": "1.0",
                    "schema_version": 1,
                    "elements": [
                      {
                        "id": "second",
                        "type": "button",
                        "sort_order": 2,
                        "is_visible": true,
                        "props": {
                          "title_ar": "احجز الآن",
                          "action": "trips",
                          "bg_color": "#0B2D5D",
                          "font_size": 99
                        }
                      },
                      {
                        "id": "hidden",
                        "type": "announcement",
                        "sort_order": 0,
                        "is_visible": false,
                        "props": { "title_ar": "مخفي" }
                      },
                      {
                        "id": "first",
                        "type": "heading",
                        "sort_order": 1,
                        "is_visible": true,
                        "props": {
                          "title_ar": "أهلا بك",
                          "font_size": 4,
                          "width_percent": 10
                        }
                      }
                    ]
                  }
                ]
              }
            }
        """.trimIndent()

        val bundle = CustomerExtensionParser.parseSyncBundle(json)
        assertEquals(45L, bundle.configRevision)
        assertEquals(1, bundle.publishedLayouts.size)
        val home = bundle.publishedLayouts.first()
        assertEquals("home", home.screenKey)
        assertEquals(3, home.versionNumber)

        val visible = home.visibleElements()
        assertEquals(2, visible.size)
        assertEquals("first", visible[0].id)
        assertEquals("second", visible[1].id)
        // Clamping verified
        assertEquals(11, visible[0].props.fontSize)
        assertEquals(25, visible[0].props.widthPercent)
        assertEquals(36, visible[1].props.fontSize)
    }

    @Test
    fun `parsePublishedLayouts neutralizes unsafe actions and non-https urls`() {
        val json = """
            {
              "success": true,
              "data": {
                "items": [
                  {
                    "id": 12,
                    "screen_key": "home",
                    "version_number": 5,
                    "elements": [
                      {
                        "id": "bad_action",
                        "type": "button",
                        "sort_order": 0,
                        "is_visible": true,
                        "props": {
                          "title_ar": "اضغط",
                          "action": "override_commission_logic",
                          "action_url": "javascript:alert(1)"
                        }
                      },
                      {
                        "id": "bad_url",
                        "type": "button",
                        "sort_order": 1,
                        "is_visible": true,
                        "props": {
                          "title_ar": "رابط",
                          "action": "external_url",
                          "action_url": "http://insecure.example/x",
                          "image_url": "javascript:alert(2)"
                        }
                      },
                      {
                        "id": "good_url",
                        "type": "banner",
                        "sort_order": 2,
                        "is_visible": true,
                        "props": {
                          "title_ar": "آمن",
                          "action": "external_url",
                          "action_url": "https://hayyansaffer.mihosting.site/offers",
                          "image_url": "uploads/banners/offer.webp"
                        }
                      }
                    ]
                  }
                ]
              }
            }
        """.trimIndent()

        val layouts = CustomerExtensionParser.parsePublishedLayouts(json)
        val els = layouts.first().elements
        assertEquals("none", els[0].props.action)
        assertNull(els[0].props.actionUrl)
        assertEquals("external_url", els[1].props.action)
        assertNull(els[1].props.actionUrl)
        assertNull(els[1].props.imageUrl)
        assertEquals("https://hayyansaffer.mihosting.site/offers", els[2].props.actionUrl)
        assertTrue(els[2].props.imageUrl?.contains("uploads/banners/offer.webp") == true)
    }

    @Test
    fun `parseSyncBundle distinguishes explicit empty layouts array from omitted key`() {
        val emptyJson = """
            {"success":true,"data":{"config_revision":12,"layouts":[]}}
        """.trimIndent()
        val omittedJson = """
            {"success":true,"data":{"config_revision":12}}
        """.trimIndent()

        val emptyBundle = CustomerExtensionParser.parseSyncBundle(emptyJson)
        assertTrue(emptyBundle.hasLayoutsField)
        assertTrue(emptyBundle.publishedLayouts.isEmpty())

        val omittedBundle = CustomerExtensionParser.parseSyncBundle(omittedJson)
        assertEquals(false, omittedBundle.hasLayoutsField)
        assertTrue(omittedBundle.publishedLayouts.isEmpty())
    }
}
