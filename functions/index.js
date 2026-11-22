/**
 * Firebase Cloud Functions - 댓글 알림 발송
 *
 * Firestore의 notifications 컬렉션에 새 문서가 생성될 때
 * FCM을 통해 게시글 작성자에게 푸시 알림을 전송합니다.
 *
 * 배포 방법:
 *   1. npm install -g firebase-tools
 *   2. firebase login
 *   3. firebase init functions  (프로젝트 루트에서 실행)
 *   4. firebase deploy --only functions
 */

const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { initializeApp } = require("firebase-admin/app");
const { getMessaging } = require("firebase-admin/messaging");
const { getFirestore } = require("firebase-admin/firestore");

initializeApp();

/**
 * notifications/{notifId} 문서 생성 시 FCM 알림 전송
 * 문서 구조:
 *   - recipientToken: string  (수신자 FCM 토큰)
 *   - title: string
 *   - body: string
 *   - postId: string
 *   - sent: boolean           (전송 완료 여부 플래그)
 */
exports.sendCommentNotification = onDocumentCreated(
  "notifications/{notifId}",
  async (event) => {
    const snap = event.data;
    if (!snap) return;

    const data = snap.data();
    const { recipientToken, title, body, postId, type, sent } = data;

    // 이미 전송된 알림이면 무시
    if (sent) return;
    if (!recipientToken) return;

    const message = {
      token: recipientToken,
      notification: { title, body },
      data: {
        postId: postId ?? "",
        type: type || "comment",
      },
      android: {
        notification: {
          channelId: "comment_notifications",
          priority: "high",
        },
      },
      apns: {
        payload: {
          aps: {
            sound: "default",
            badge: 1,
          },
        },
      },
    };

    try {
      await getMessaging().send(message);
      // 전송 완료 플래그 업데이트
      await getFirestore()
        .collection("notifications")
        .doc(event.params.notifId)
        .update({ sent: true, sentAt: new Date() });

      console.log(`[FCM] 알림 전송 성공: ${event.params.notifId}`);
    } catch (err) {
      console.error(`[FCM] 알림 전송 실패: ${event.params.notifId}`, err);
    }
  }
);
