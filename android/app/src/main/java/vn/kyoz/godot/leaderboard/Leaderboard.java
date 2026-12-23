package vn.kyoz.godot.leaderboard;

import android.app.Activity;
import android.util.Log;

import androidx.annotation.NonNull;

import com.google.android.gms.games.AuthenticationResult;
import com.google.android.gms.games.PlayGames;
import com.google.android.gms.games.PlayGamesSdk;
import com.google.android.gms.games.leaderboard.LeaderboardScore;
import com.google.android.gms.games.leaderboard.LeaderboardVariant;
import com.google.android.gms.tasks.Task;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.HashSet;
import java.util.Set;

public class Leaderboard extends GodotPlugin {
    private static final String TAG = "GodotLeaderboard";
    private static final int SHOW_LEADERBOARD_REQUEST_CODE = 9003;
    private boolean isInitialized = false;


    public Leaderboard(Godot godot) {
        super(godot);
        initialize();
    }

    @NonNull
    @Override
    public String getPluginName() {
        return "Leaderboard";
    }


    @NonNull
    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> signals = new HashSet<>();

        signals.add(new SignalInfo("on_leaderboard_error", String.class));
        signals.add(new SignalInfo("on_leaderboard_event", String.class));
        signals.add(new SignalInfo("on_authenticated", Boolean.class));
        signals.add(new SignalInfo("on_high_score_fetched", Integer.class));

        return signals;
    }

    // Must be called before using any Play Games API. It fails when the APP_ID is not
    // in the AndroidManifest.xml, the game must be able to run without the leaderboard.
    private synchronized boolean initialize() {
        if (isInitialized) {
            return true;
        }

        Activity activity = getActivity();
        if (activity == null) {
            return false;
        }

        try {
            PlayGamesSdk.initialize(activity.getApplicationContext());
            isInitialized = true;
        } catch (Exception e) {
            Log.e(TAG, "Can't init Play Games SDK, check the APP_ID in your AndroidManifest.xml", e);
        }

        return isInitialized;
    }

    // Return null (and emit the error) if can't use Play Games now
    private Activity getReadyActivity() {
        Activity activity = getActivity();

        if (activity == null || !initialize()) {
            emitSignal("on_leaderboard_error", "ERROR_INIT");
            return null;
        }

        return activity;
    }

    @UsedByGodot
    public void check_authenticated() {
        Activity activity = getReadyActivity();
        if (activity == null) {
            emitSignal("on_authenticated", false);
            return;
        }

        try {
            PlayGames.getGamesSignInClient(activity).isAuthenticated().addOnCompleteListener(this::onAuthenticationCompleted);
        } catch (Exception e) {
            emitError("ERROR_INIT", e);
            emitSignal("on_authenticated", false);
        }
    }

    @UsedByGodot
    public void signIn() {
        Activity activity = getReadyActivity();
        if (activity == null) {
            emitSignal("on_authenticated", false);
            return;
        }

        try {
            PlayGames.getGamesSignInClient(activity).signIn().addOnCompleteListener(this::onAuthenticationCompleted);
        } catch (Exception e) {
            emitError("ERROR_INIT", e);
            emitSignal("on_authenticated", false);
        }
    }

    // The task is also successful when the player is not signed in, so must check the result
    private void onAuthenticationCompleted(Task<AuthenticationResult> task) {
        boolean isAuthenticated = task.isSuccessful()
                && task.getResult() != null
                && task.getResult().isAuthenticated();

        emitSignal("on_authenticated", isAuthenticated);
    }

    @UsedByGodot
    public void fetchHighScore(String leaderboard_id) {
        Activity activity = getReadyActivity();
        if (activity == null) {
            return;
        }

        try {
            PlayGames.getLeaderboardsClient(activity)
                    .loadCurrentPlayerLeaderboardScore(
                            leaderboard_id,
                            LeaderboardVariant.TIME_SPAN_ALL_TIME,
                            LeaderboardVariant.COLLECTION_PUBLIC
                    )
                    .addOnCompleteListener(task -> {
                        if (!task.isSuccessful() || task.getResult() == null) {
                            emitError("ERROR_FETCH_HIGHSCORE_FAILED", task.getException());
                            return;
                        }

                        LeaderboardScore score = task.getResult().get();
                        if (score == null) {
                            emitError("PLAYER_NO_SCORE", null);
                            return;
                        }

                        emitSignal("on_high_score_fetched", (int) score.getRawScore());
                    });
        } catch (Exception e) {
            emitError("ERROR_FETCH_HIGHSCORE_FAILED", e);
        }
    }

    @UsedByGodot
    public void submitHighScore(String leaderboard_id, int high_score) {
        Activity activity = getReadyActivity();
        if (activity == null) {
            return;
        }

        try {
            PlayGames.getLeaderboardsClient(activity)
                    .submitScoreImmediate(leaderboard_id, high_score)
                    .addOnCompleteListener(task -> {
                        if (task.isSuccessful()) {
                            emitSignal("on_leaderboard_event", "EVENT_SUBMIT_SCORE_OK");
                        } else {
                            Log.e(TAG, "EVENT_SUBMIT_SCORE_ERROR", task.getException());
                            emitSignal("on_leaderboard_event", "EVENT_SUBMIT_SCORE_ERROR");
                        }
                    });
        } catch (Exception e) {
            Log.e(TAG, "EVENT_SUBMIT_SCORE_ERROR", e);
            emitSignal("on_leaderboard_event", "EVENT_SUBMIT_SCORE_ERROR");
        }
    }

    @UsedByGodot
    public void show(String leaderboard_id) {
        Activity activity = getReadyActivity();
        if (activity == null) {
            return;
        }

        try {
            PlayGames.getLeaderboardsClient(activity)
                    .getLeaderboardIntent(leaderboard_id)
                    .addOnCompleteListener(task -> {
                        // This takes a while, the player may have closed the game
                        Activity currentActivity = getActivity();

                        if (!task.isSuccessful() || task.getResult() == null || currentActivity == null || currentActivity.isFinishing()) {
                            emitError("ERROR_CANT_SHOW_LEADERBOARD", task.getException());
                            return;
                        }

                        try {
                            currentActivity.startActivityForResult(task.getResult(), SHOW_LEADERBOARD_REQUEST_CODE);
                        } catch (Exception e) {
                            emitError("ERROR_CANT_SHOW_LEADERBOARD", e);
                        }
                    });
        } catch (Exception e) {
            emitError("ERROR_CANT_SHOW_LEADERBOARD", e);
        }
    }

    private void emitError(String errorCode, Exception e) {
        Log.e(TAG, errorCode, e);
        emitSignal("on_leaderboard_error", errorCode);
    }
}
