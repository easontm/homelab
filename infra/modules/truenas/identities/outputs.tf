output "identities" {
  value = {
    for name, account in truenas_user.shared : name => {
      user_id  = account.id
      group_id = truenas_group.shared[name].id
      uid      = account.uid
      gid      = truenas_group.shared[name].gid
      username = account.username
      group    = truenas_group.shared[name].name
    }
  }
}

output "cloudsync_credential_ids" {
  value = { for alias, credential in data.truenas_cloudsync_credentials.existing : alias => credential.id }
}
