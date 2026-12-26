
package com.medidesk.identity.service;

import com.medidesk.identity.entity.User;
import com.medidesk.identity.repository.UserRepository;
import org.springframework.stereotype.Service;

import java.util.Optional;

@Service
public class UserService {

    private final UserRepository userRepository;

    public UserService(UserRepository userRepository) {
        this.userRepository = userRepository;
    }

    public Optional<User> findUserByLoginIdentifier(String loginIdentifier) {
        return userRepository.findByLoginIdentifier(loginIdentifier);
    }
}
