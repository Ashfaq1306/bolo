package bd.bolo.bolo_app.access

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** Tap by name refuses when what would actually be pressed is risky (docs/16 § 16.13). */
class ScreenTapSafetyTest {
    private fun risky(vararg labels: String?) = BoloAccessibilityService.firstRisky(labels.toList())

    @Test fun plainTextInsideAnOrderButtonIsRefused() {
        // The user said "tap 1200"; the clickable parent is "Place order".
        assertEquals("Place order", risky("৳1,200", null, "Place order"))
    }

    @Test fun banglaPayButtonAroundAnAmountIsRefused() {
        assertEquals("পেমেন্ট করুন", risky("৫০০", "পেমেন্ট করুন"))
    }

    @Test fun ordinaryRowsStayTappable() {
        assertNull(risky("Rahim", "Last seen today", null, "Use Messages without an account"))
        assertNull(risky(null, "", "  "))
    }
}

/** The walk over what a click would press: complete, or refused. */
class PressedLabelsTest {
    private data class Node(val text: String?, val kids: List<Node?> = emptyList())
    private fun labels(root: Node, max: Int = 60) =
        BoloAccessibilityService.labelsUnder(root, { it.kids }, { listOf(it.text) }, max)

    @Test fun findsALabelDeepInsideTheButton() {
        val button = Node(null, listOf(Node("৳1,200"), Node(null, listOf(null, Node("Place order")))))
        assertEquals("Place order", BoloAccessibilityService.firstRisky(labels(button)!!))
    }

    @Test fun tooManyNodesIsRefusedNotPartlyChecked() {
        // A risky label past the limit must not be missed: the walk gives up.
        val big = Node(null, List(70) { Node("item $it") } + Node("Pay now"))
        assertNull(labels(big))
        assertEquals(72, labels(big, max = 100)!!.size)
    }
}
