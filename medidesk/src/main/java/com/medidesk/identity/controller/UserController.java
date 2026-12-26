package com.medidesk.identity.controller;

import com.medidesk.identity.dto.UserResponse;
import com.medidesk.identity.entity.User;
import com.medidesk.identity.service.UserService;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Optional;

@RestController
@RequestMapping("/api/users")
public class UserController {

    private final UserService userService;

    public UserController(UserService userService) {
        this.userService = userService;
    }

    @GetMapping("/{loginIdentifier}")
    public ResponseEntity<UserResponse> getUserByLoginIdentifier(
            @PathVariable String loginIdentifier) {

        Optional<User> userOptional = userService.findUserByLoginIdentifier(loginIdentifier);

        if (userOptional.isEmpty()) {
            return ResponseEntity.notFound().build();
        }

        User user = userOptional.get();

        UserResponse response = new UserResponse(
                user.getId(),
                user.getLoginIdentifier(),
                user.getRole(),
                user.getAccountStatus());

        return ResponseEntity.ok(response);
    }
}