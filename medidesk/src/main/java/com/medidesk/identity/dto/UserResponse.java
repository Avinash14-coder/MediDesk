
package com.medidesk.identity.dto;

import com.medidesk.identity.entity.UserRole;
import com.medidesk.identity.entity.AccountStatus;

public class UserResponse {

    private Long id;
    private String loginIdentifier;
    private UserRole role;
    private AccountStatus accountStatus;

    public UserResponse(Long id, String loginIdentifier,
            UserRole role, AccountStatus accountStatus) {
        this.id = id;
        this.loginIdentifier = loginIdentifier;
        this.role = role;
        this.accountStatus = accountStatus;
    }

    public Long getId() {
        return id;
    }

    public String getLoginIdentifier() {
        return loginIdentifier;
    }

    public UserRole getRole() {
        return role;
    }

    public AccountStatus getAccountStatus() {
        return accountStatus;
    }
}
