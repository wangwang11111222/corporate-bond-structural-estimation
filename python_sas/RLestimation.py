import gym
from gym import spaces
import numpy as np
from stable_baselines3 import DQN
from stable_baselines3.common.env_checker import check_env
import torch
import torch
from torch import nn


class Dlear_value(nn.Module):


class DealerEnv(gym.Env):
    def __init__(self, d, q, theta, alpha, observed_spread, beta, k, sigma, v_lower, v_upper):
        super(DealerEnv, self).__init__()

        # Store the fixed state variables
        self.d = d
        self.q = q
        self.theta = theta
        self.alpha = alpha
        self.observed_spread = observed_spread

        # Initialize the parameters to be estimated
        self.beta = beta  # Discount factor
        self.k = k  # Inventory cost
        self.sigma = sigma  # Bargaining power
        self.v_lower = v_lower  # Lower bound for v
        self.v_upper = v_upper  # Upper bound for v

        # Discretize continuous action space into finite actions for search effort
        self.search_effort_bins = np.linspace(0, 1, 10)
        self.action_space = spaces.Discrete(len(self.search_effort_bins))

        # Observation space: [d, q, theta, alpha]
        self.observation_space = spaces.Box(low=0, high=1, shape=(4,), dtype=np.float32)

        # Initial state
        self.state = np.array([self.d, self.q, self.theta, self.alpha])
        self.done = False

    def reset(self):
        # Reset to the initial state
        self.state = np.array([self.d, self.q, self.theta, self.alpha])
        self.done = False
        return self.state

    def step(self, action):
        d, q, theta, alpha = self.state
        search_effort = self.search_effort_bins[action]

        # Calculate the value function V based on the given Bellman equation
        V = self.calculate_value(d, q, theta, alpha, search_effort)

        # Calculate the spread
        estimated_spread = self.calculate_spread(V, d, q, theta, alpha)

        # Reward is the estimated spread
        reward = estimated_spread

        # Check if the episode is done (if any termination condition is met, here we assume a single step per episode)
        self.done = True

        return self.state, reward, self.done, {}

    def calculate_value(self, d, q, theta, alpha, e):
        # Implement the Bellman equation (19) from the image
        pc_va = lambda va: self.sigma * (va + theta / (1 - alpha))
        pd_va = lambda va: 0.5 * (va + theta / (1 - alpha))
        
        # Integrate over va
        integral_pc = self.integrate(pc_va)
        integral_pd = self.integrate(pd_va)
        
        F_q_e = self.F(q, e)
        Fv_val = self.Fv(d, q, theta, alpha)
        s_e_d = self.search_cost(e, d)
        
        A = self.sigma + F_q_e * (0.5 - self.sigma)
        B = (1 - alpha * self.beta) / (alpha * beta) * 2 * (self.v_upper - self.v_lower)
        D = 2 * (self.v_upper - self.v_lower) * (theta * (1 - 1 / (alpha * beta)) - self.k / beta - s_e_d / q)
        
        tilde_v = (2 * A * self.v_upper + B - np.sqrt((2 * A * self.v_upper + B)**2 - 4 * A * (A * self.v_upper**2 + D))) / (2 * A)
        
        V = (theta * q +
             (1 - F_q_e) * q * integral_pc +
             F_q_e * q * integral_pd +
             Fv_val * alpha * (self.beta * V - self.k * q) -
             s_e_d)
        return V

    def calculate_spread(self, V, d, q, theta, alpha):
        # Calculate the spread based on the Bellman equation
        vc = 1  # Assuming some constant client valuation for simplicity
        spread = self.sigma * (vc - 0) - (1 - self.sigma) * [(1 - alpha * self.beta) * V / q + alpha * self.k]
        return spread

    def F(self, q, e):
        # Using a neural network or other RL method to approximate this
        return np.clip(self.approximate_F(q, e), 0, 1)

    def approximate_F(self, q, e):
        # Placeholder for the neural network or other approximation method
        # This is where the DQN will learn the function
        return np.random.random()

    def integrate(self, func):
        # Placeholder for integration over F_v
        va_samples = np.linspace(0, 1, 100)  # Simulating the integration
        return np.mean([func(va) for va in va_samples])

    def Fv(self, d, q, theta, alpha):
        # Using a neural network or other RL method to approximate this
        return np.clip(self.approximate_Fv(d, q, theta, alpha), 0, 1)

    def approximate_Fv(self, d, q, theta, alpha):
        # Placeholder for the neural network or other approximation method
        # This is where the DQN will learn the function
        return np.random.random()

    def search_cost(self, e, d):
        # Placeholder for search cost function s(e; d)
        return e * d

    def discretize_action(self, action):
        return self.search_effort_bins[action]

# Example usage:
d, q, theta, alpha = 0.3, 0.4, 0.05, 0.9
observed_spread = 0.02  # Example observed spread
beta, k, sigma = 0.99, 0.01, 0.5
v_lower, v_upper = 0.1, 0.9
env = DealerEnv(d, q, theta, alpha, observed_spread, beta, k, sigma, v_lower, v_upper)

# Check if the environment is valid
check_env(env)

# Create the DQN model
model = DQN("MlpPolicy", env, verbose=1)

# Train the agent
model.learn(total_timesteps=10000)

# Test the trained agent
obs = env.reset()
total_reward = 0
while True:
    action, _states = model.predict(obs)
    obs, reward, done, info = env.step(action)
    total_reward += reward
    if done:
        break

print("Total reward:", total_reward)













class MultiObservationDealerEnv(gym.Env):
    def __init__(self, observations):
        super(MultiObservationDealerEnv, self).__init__()

        # List of fixed state variables (observations)
        self.observations = observations
        self.current_observation = 0

        # Discretize continuous action space into finite actions
        self.search_effort_bins = np.linspace(0, 1, 10)
        self.action_space = spaces.Discrete(len(self.search_effort_bins))

        # Observation space: [d, q, theta, alpha]
        self.observation_space = spaces.Box(low=0, high=1, shape=(4,), dtype=np.float32)

        # Initial state
        self.state = np.zeros(4)
        self.done = False

    def reset(self):
        # Reset to the next observation
        self.state = np.array(self.observations[self.current_observation])
        self.current_observation = (self.current_observation + 1) % len(self.observations)
        self.done = False
        return self.state

    def step(self, action):
        d, q, theta, alpha = self.state
        search_effort = self.discretize_action(action)

        # Calculate the value function V based on the given Bellman equation
        V = self.calculate_value(d, q, theta, alpha, search_effort)

        # Reward is the value of the bond minus the search cost
        reward = V - self.search_cost(search_effort, d)

        # Check if the episode is done (if any termination condition is met, here we assume a single step per episode)
        self.done = True

        return self.state, reward, self.done, {}

    def calculate_value(self, d, q, theta, alpha, e):
        # Implement the Bellman equation (19) from the image
        pc_va = lambda va: self.sigma * (va + theta / (1 - alpha))
        pd_va = lambda va: 0.5 * (va + theta / (1 - alpha))
        
        # Integrate over va
        integral_pc = self.integrate(pc_va)
        integral_pd = self.integrate(pd_va)
        
        F_q_e = self.F(q, e)
        Fv_val = self.Fv(d, q, theta, alpha)
        s_e_d = self.search_cost(e, d)
        
        V = (theta * q +
             (1 - F_q_e) * q * integral_pc +
             F_q_e * q * integral_pd +
             Fv_val * alpha * (self.beta * V - self.k * q) -
             s_e_d)
        return V

    def F(self, q, e):
        # Placeholder for the function F(q; e)
        return 1 - np.exp(-e * q)

    def integrate(self, func):
        # Placeholder for integration over F_v
        va_samples = np.linspace(0, 1, 100)  # Simulating the integration
        return np.mean([func(va) for va in va_samples])

    def Fv(self, d, q, theta, alpha):
        # Placeholder for F_v function
        return 0.5

    def search_cost(self, e, d):
        # Placeholder for search cost function s(e; d)
        return e * d

    def discretize_action(self, action):
        return self.search_effort_bins[action]

# Example usage with multiple observations:
observations = [
    [0.3, 0.4, 0.05, 0.9],
    [0.5, 0.6, 0.07, 0.85],
    [0.2, 0.3, 0.04, 0.95],
    # Add more observations as needed
]
env = MultiObservationDealerEnv(observations)

# Check if the environment is valid
check_env(env)

# Create the DQN model
model = DQN("MlpPolicy", env, verbose=1)

# Train the
