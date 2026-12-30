package bd.bolo.bolo_app

import android.media.AudioManager
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class SpeechFocusTest {
    @Test
    fun `a call or player stops Bolo, a notification sound does not`() {
        assertTrue(SpeechFocus.isLost(AudioManager.AUDIOFOCUS_LOSS))
        assertTrue(SpeechFocus.isLost(AudioManager.AUDIOFOCUS_LOSS_TRANSIENT))
        assertFalse(SpeechFocus.isLost(AudioManager.AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK))
        assertFalse(SpeechFocus.isLost(AudioManager.AUDIOFOCUS_GAIN))
    }
}
