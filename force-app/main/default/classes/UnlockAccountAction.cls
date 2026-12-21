public class UnlockAccountAction {
    @InvocableMethod(label='Unlock Account Record')
    public static void unlock(List<Id> accountIds) {
        System.debug(
            'UnlockAccountAction started. Running user: ' + UserInfo.getUserName()
            + ' | Account Ids: ' + accountIds);

        List<Approval.UnlockResult> results = Approval.unlock(accountIds, false);

        for (Approval.UnlockResult r : results) {
            if (r.isSuccess()) {
                System.debug(
                    'Unlock SUCCESS for Account: ' + r.getId());
            } else {
                for (Database.Error e : r.getErrors()) {
                    System.debug(
                        'Unlock FAILED for Account: ' + r.getId() + ' | '
                        + e.getStatusCode() + ' - ' + e.getMessage());
                }
            }
        }
    }
}