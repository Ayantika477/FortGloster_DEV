public class AttendanceSharingService1 {
    public static void handleDailyLogSharing(Set<Id> logIds) {
        System.enqueueJob(new DailyLogSharingQueueable(logIds));
    }
}